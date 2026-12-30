import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../../core/constants/app_colors.dart';
import 'media_permissions.dart';

class JitsiServerOption {
  final String domain;
  final String label;

  const JitsiServerOption({required this.domain, required this.label});
}

const List<JitsiServerOption> kJitsiServerOptions = [
  JitsiServerOption(domain: 'meet.element.io', label: 'Element Meet (Primary)'),
  JitsiServerOption(
    domain: 'jitsi.member.fsf.org',
    label: 'FSF Meet (Mirror)',
  ),
  JitsiServerOption(domain: 'meet.jit.si', label: 'Jitsi Public (Fallback)'),
];

enum _StagePhase { loading, connected, error }

class JitsiClassroomStage extends StatefulWidget {
  final String roomName;
  final String displayName;
  final bool isTeacher;
  final bool isMuted;
  final bool isCameraOn;
  final String domain;
  final void Function({bool? isMuted, bool? isCameraOn})? onMediaStateChanged;
  final ValueChanged<String>? onError;
  final VoidCallback? onConferenceJoined;
  final VoidCallback? onConferenceClosed;
  final ValueChanged<String>? onDomainChanged;

  const JitsiClassroomStage({
    super.key,
    required this.roomName,
    required this.displayName,
    required this.isTeacher,
    required this.isMuted,
    required this.isCameraOn,
    this.domain = 'meet.element.io',
    this.onMediaStateChanged,
    this.onError,
    this.onConferenceJoined,
    this.onConferenceClosed,
    this.onDomainChanged,
  });

  @override
  State<JitsiClassroomStage> createState() => _JitsiClassroomStageState();
}

class _JitsiClassroomStageState extends State<JitsiClassroomStage> {
  static int _viewCounter = 0;

  late final String _viewType;
  web.HTMLDivElement? _container;
  JSObject? _jitsiApi;
  final Map<String, JSFunction> _jsListeners = {};

  late String _activeDomain;
  _StagePhase _phase = _StagePhase.loading;
  String? _errorTitle;
  String? _errorMessage;
  String? _mediaWarning;

  bool _isDisposed = false;
  bool _isJoined = false;
  bool _jitsiAudioMuted = true;
  bool _jitsiVideoMuted = true;
  int _sessionEpoch = 0;
  Timer? _connectWatchdog;

  String get _safeRoomName {
    final sanitized = widget.roomName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '-');
    return sanitized;
  }

  String get _fallbackMeetingUrl {
    final encodedName = Uri.encodeComponent(widget.displayName);
    final safeRoom = Uri.encodeComponent(_safeRoomName);
    return 'https://$_activeDomain/$safeRoom#userInfo.displayName="$encodedName"&config.prejoinConfig.enabled=false&config.prejoinPageEnabled=false';
  }

  @override
  void initState() {
    super.initState();
    _activeDomain = widget.domain;
    _jitsiAudioMuted = widget.isMuted;
    _jitsiVideoMuted = !widget.isCameraOn;

    _viewCounter++;
    _viewType = 'anhire-jitsi-stage-$_viewCounter';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final div = web.document.createElement('div') as web.HTMLDivElement;
      div.id = 'anhire-jitsi-container-$_viewCounter-$viewId';
      div.style.width = '100%';
      div.style.height = '100%';
      div.style.position = 'relative';
      div.style.borderRadius = '12px';
      div.style.overflow = 'hidden';
      div.style.backgroundColor = '#0C131F';
      _container = div;
      return div;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _startMeetingSession());
  }

  Future<void> _ensureExternalApiScript(String domain) async {
    const scriptId = 'anhire-jitsi-external-api';
    const loadedDomainKey = '__anhireJitsiScriptDomain';

    final loadedDomain =
        (globalContext[loadedDomainKey] as JSString?)?.toDart;
    final hasCtor = globalContext.has('JitsiMeetExternalAPI');

    // Also detect preloaded <script defer src="https://meet.element.io/external_api.js">
    if (hasCtor && (loadedDomain == domain || (loadedDomain == null && domain == 'meet.element.io'))) {
      globalContext[loadedDomainKey] = domain.toJS;
      return;
    }

    // Remove previous dynamic script if switching domains
    final existing = web.document.getElementById(scriptId);
    existing?.remove();

    final completer = Completer<void>();
    final script =
        web.document.createElement('script') as web.HTMLScriptElement;
    script.id = scriptId;
    script.src = 'https://$domain/external_api.js';
    script.async = true;

    late JSFunction onLoadFn;
    late JSFunction onErrFn;

    onLoadFn = ((JSAny? _) {
      script.removeEventListener('load', onLoadFn);
      script.removeEventListener('error', onErrFn);
      if (globalContext.has('JitsiMeetExternalAPI')) {
        globalContext[loadedDomainKey] = domain.toJS;
        if (!completer.isCompleted) completer.complete();
      } else {
        if (!completer.isCompleted) {
          completer.completeError(
            'Jitsi External API script loaded from $domain, but JitsiMeetExternalAPI was undefined.',
          );
        }
      }
    }).toJS;

    onErrFn = ((JSAny? _) {
      script.removeEventListener('load', onLoadFn);
      script.removeEventListener('error', onErrFn);
      if (!completer.isCompleted) {
        completer.completeError(
          'Failed to load video conferencing SDK from $domain. The server may be unreachable or blocked by your network.',
        );
      }
    }).toJS;

    script.addEventListener('load', onLoadFn);
    script.addEventListener('error', onErrFn);
    web.document.head?.appendChild(script);

    await completer.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () => throw TimeoutException(
        'Loading video conferencing SDK from $domain timed out after 12 seconds.',
      ),
    );
  }

  Future<web.HTMLDivElement?> _waitForConnectedContainer(int epoch) async {
    for (int i = 0; i < 60; i++) {
      if (_isDisposed || epoch != _sessionEpoch) return null;
      final c = _container;
      if (c != null && c.isConnected) return c;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return _container;
  }

  void _disposeJitsiInstance() {
    _connectWatchdog?.cancel();
    _connectWatchdog = null;
    _isJoined = false;

    final api = _jitsiApi;
    _jitsiApi = null;
    if (api != null) {
      for (final entry in _jsListeners.entries) {
        try {
          api.callMethod('removeListener'.toJS, entry.key.toJS, entry.value);
        } catch (_) {}
      }
      _jsListeners.clear();
      try {
        api.callMethod('dispose'.toJS);
      } catch (_) {}
    }

    final c = _container;
    if (c != null) {
      try {
        c.replaceChildren(''.toJS);
      } catch (_) {
        try {
          c.innerHTML = ''.toJS;
        } catch (_) {}
      }
    }
  }

  void _attachJitsiListener(
    JSObject api,
    String event,
    void Function(JSObject? payload) handler,
  ) {
    final fn = ((JSAny? arg) {
      if (_isDisposed) return;
      handler(arg != null && arg.isA<JSObject>() ? arg as JSObject : null);
    }).toJS;
    _jsListeners[event] = fn;
    api.callMethod('addListener'.toJS, event.toJS, fn);
  }

  String _extractErrorMessage(JSObject? payload, String fallback) {
    if (payload == null) return fallback;
    try {
      String? msg;
      String? name;
      String? type;
      if (payload.has('message')) {
        msg = (payload['message'] as JSString?)?.toDart;
      }
      if (payload.has('name')) {
        name = (payload['name'] as JSString?)?.toDart;
      }
      if (payload.has('type')) {
        type = (payload['type'] as JSString?)?.toDart;
      }
      if (payload.has('error') && payload['error'].isA<JSObject>()) {
        final inner = payload['error'] as JSObject;
        if (inner.has('message')) {
          msg ??= (inner['message'] as JSString?)?.toDart;
        }
        if (inner.has('name')) {
          name ??= (inner['name'] as JSString?)?.toDart;
        }
      }
      final combined = '$name $type $msg';
      if (combined.contains('NotAllowedError') ||
          combined.contains('permission_denied') ||
          combined.contains('Permission denied')) {
        return 'Browser permission was denied for camera or microphone. Allow access in your browser site settings and retry.';
      }
      if (combined.contains('NotFoundError') ||
          combined.contains('device_not_found')) {
        return 'No camera or microphone hardware was detected on this device.';
      }
      if (combined.contains('NotReadableError')) {
        return 'Camera or microphone is currently in use by another app or tab.';
      }
      if (msg != null && msg.trim().isNotEmpty) {
        return msg.trim();
      }
      if (type != null && type.trim().isNotEmpty) {
        return type.trim();
      }
    } catch (_) {}
    return fallback;
  }

  Future<void> _reconcileInitialMediaState(int epoch) async {
    final api = _jitsiApi;
    if (api == null || _isDisposed || epoch != _sessionEpoch) return;

    try {
      final audioRes =
          await (api.callMethod('isAudioMuted'.toJS) as JSPromise<JSBoolean>)
              .toDart;
      final actualAudioMuted = audioRes.toDart;
      _jitsiAudioMuted = actualAudioMuted;
      if (actualAudioMuted != widget.isMuted && !_isDisposed && epoch == _sessionEpoch) {
        api.callMethod('executeCommand'.toJS, 'toggleAudio'.toJS);
      }
    } catch (_) {}

    try {
      final videoRes =
          await (api.callMethod('isVideoMuted'.toJS) as JSPromise<JSBoolean>)
              .toDart;
      final actualVideoMuted = videoRes.toDart;
      _jitsiVideoMuted = actualVideoMuted;
      final desiredVideoMuted = !widget.isCameraOn;
      if (actualVideoMuted != desiredVideoMuted &&
          !_isDisposed &&
          epoch == _sessionEpoch) {
        api.callMethod('executeCommand'.toJS, 'toggleVideo'.toJS);
      }
    } catch (_) {}
  }

  Future<void> _startMeetingSession() async {
    if (_isDisposed) return;
    final epoch = ++_sessionEpoch;
    _disposeJitsiInstance();

    if (mounted) {
      setState(() {
        _phase = _StagePhase.loading;
        _errorTitle = null;
        _errorMessage = null;
        _mediaWarning = null;
      });
    }

    // 1. Validate room name
    final room = _safeRoomName;
    if (room.length < 3) {
      _setError(
        'Invalid Meeting Room',
        'The classroom room ID ("${widget.roomName}") is empty or invalid. Ask the teacher to recreate or restart the class.',
      );
      return;
    }

    // 2. Network check
    if (!web.window.navigator.onLine) {
      _setError(
        'No Internet Connection',
        'Your browser appears to be offline. Reconnect to the internet and tap Retry.',
      );
      return;
    }

    // 3. Load official Jitsi External API for the selected domain
    try {
      await _ensureExternalApiScript(_activeDomain);
    } catch (e) {
      if (_isDisposed || epoch != _sessionEpoch) return;
      _setError(
        'Video Server Unavailable',
        e.toString(),
      );
      return;
    }

    // 4. Wait until HtmlElementView container is attached to live DOM
    final container = await _waitForConnectedContainer(epoch);
    if (_isDisposed || epoch != _sessionEpoch) return;
    if (container == null) {
      _setError(
        'Classroom Container Error',
        'Could not mount the live video container cleanly. Please tap Retry.',
      );
      return;
    }

    // 5. Build official JitsiMeetExternalAPI options cleanly with explicit JSObject
    try {
      final ctor = globalContext['JitsiMeetExternalAPI'] as JSFunction?;
      if (ctor == null) {
        _setError(
          'Jitsi External API Unavailable',
          'Could not initialize video conferencing from $_activeDomain.',
        );
        return;
      }

      final options = JSObject();
      options['roomName'] = room.toJS;
      options['parentNode'] = container;
      options['width'] = '100%'.toJS;
      options['height'] = '100%'.toJS;
      options['userInfo'] =
          <String, Object?>{'displayName': widget.displayName}.jsify();
      options['configOverwrite'] = <String, Object?>{
        'startWithAudioMuted': widget.isMuted,
        'startWithVideoMuted': !widget.isCameraOn,
        'prejoinPageEnabled': false,
        'prejoinConfig': <String, Object?>{'enabled': false},
        'disableDeepLinking': true,
        'enableNoAudioDetection': true,
        'enableNoisyMicDetection': true,
      }.jsify();
      options['interfaceConfigOverwrite'] = <String, Object?>{
        'SHOW_JITSI_WATERMARK': false,
        'SHOW_WATERMARK_FOR_GUESTS': false,
        'MOBILE_APP_PROMO': false,
        'TOOLBAR_BUTTONS': <String>[
          'microphone',
          'camera',
          if (widget.isTeacher) 'desktop',
          'raisehand',
          'tileview',
          'fullscreen',
          'settings',
        ],
      }.jsify();

      final api = ctor.callAsConstructor<JSObject>(
        _activeDomain.toJS,
        options,
      );
      _jitsiApi = api;

      // Ensure iframe always delegates WebRTC camera/mic/display permissions
      final iframe =
          container.querySelector('iframe') as web.HTMLIFrameElement?;
      if (iframe != null) {
        iframe.allow =
            'camera; microphone; autoplay; fullscreen; display-capture; clipboard-write; speaker-selection';
        iframe.setAttribute('allowfullscreen', 'true');
        iframe.style.width = '100%';
        iframe.style.height = '100%';
        iframe.style.border = 'none';
      }

      _attachJitsiListener(api, 'videoConferenceJoined', (_) {
        if (_isDisposed || epoch != _sessionEpoch) return;
        _connectWatchdog?.cancel();
        _isJoined = true;
        if (mounted) {
          setState(() => _phase = _StagePhase.connected);
        }
        widget.onConferenceJoined?.call();
        _reconcileInitialMediaState(epoch);
      });

      _attachJitsiListener(api, 'audioMuteStatusChanged', (payload) {
        if (_isDisposed || epoch != _sessionEpoch || payload == null) return;
        try {
          if (payload.has('muted')) {
            final muted = (payload['muted'] as JSBoolean).toDart;
            _jitsiAudioMuted = muted;
            widget.onMediaStateChanged?.call(isMuted: muted);
          }
        } catch (_) {}
      });

      _attachJitsiListener(api, 'videoMuteStatusChanged', (payload) {
        if (_isDisposed || epoch != _sessionEpoch || payload == null) return;
        try {
          if (payload.has('muted')) {
            final muted = (payload['muted'] as JSBoolean).toDart;
            _jitsiVideoMuted = muted;
            widget.onMediaStateChanged?.call(isCameraOn: !muted);
          }
        } catch (_) {}
      });

      _attachJitsiListener(api, 'cameraError', (payload) {
        final msg = _extractErrorMessage(
          payload,
          'Camera could not be started. Check permissions or close other apps using the camera.',
        );
        if (mounted) setState(() => _mediaWarning = msg);
        widget.onError?.call(msg);
      });

      _attachJitsiListener(api, 'micError', (payload) {
        final msg = _extractErrorMessage(
          payload,
          'Microphone could not be started. Check browser audio permissions.',
        );
        if (mounted) setState(() => _mediaWarning = msg);
        widget.onError?.call(msg);
      });

      _attachJitsiListener(api, 'errorOccurred', (payload) {
        final msg = _extractErrorMessage(payload, '');
        if (msg.isNotEmpty) {
          widget.onError?.call(msg);
        }
      });

      _attachJitsiListener(api, 'conferenceFailed', (payload) {
        if (_isDisposed || epoch != _sessionEpoch) return;
        _setError(
          'Conference Connection Failed',
          _extractErrorMessage(
            payload,
            'Could not connect to room "$room" on $_activeDomain.',
          ),
        );
      });

      _attachJitsiListener(api, 'connectionFailed', (payload) {
        if (_isDisposed || epoch != _sessionEpoch) return;
        _setError(
          'Network Connection Failed',
          _extractErrorMessage(
            payload,
            'Lost connection to $_activeDomain. Please check your network or try a mirror server.',
          ),
        );
      });

      _attachJitsiListener(api, 'readyToClose', (_) {
        if (_isDisposed || epoch != _sessionEpoch) return;
        widget.onConferenceClosed?.call();
      });

      // Watchdog: catches X-Frame-Options / 502 / CSP frame refusal cleanly
      _connectWatchdog = Timer(const Duration(seconds: 22), () {
        if (_isDisposed || epoch != _sessionEpoch || _isJoined) return;
        _setError(
          'Connection Timed Out or Blocked ($_activeDomain)',
          'The video server "$_activeDomain" did not complete joining within 22 seconds (it may be experiencing an outage, blocking embeds, or blocked by a browser extension/firewall). Try Retry or switch to another video server below.',
        );
      });
    } catch (e) {
      if (_isDisposed || epoch != _sessionEpoch) return;
      _setError(
        'Jitsi Initialization Error',
        'Could not start live meeting: $e',
      );
    }
  }

  void _setError(String title, String message) {
    _connectWatchdog?.cancel();
    widget.onError?.call(message);
    if (!mounted) return;
    setState(() {
      _phase = _StagePhase.error;
      _errorTitle = title;
      _errorMessage = message;
    });
  }

  void _switchDomain(String newDomain) {
    if (_activeDomain == newDomain && _phase != _StagePhase.error) return;
    setState(() {
      _activeDomain = newDomain;
    });
    widget.onDomainChanged?.call(newDomain);
    _startMeetingSession();
  }

  @override
  void didUpdateWidget(covariant JitsiClassroomStage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.domain != oldWidget.domain && widget.domain != _activeDomain) {
      _activeDomain = widget.domain;
      _startMeetingSession();
      return;
    }

    if (widget.roomName != oldWidget.roomName) {
      _startMeetingSession();
      return;
    }

    final api = _jitsiApi;
    if (api != null && _isJoined) {
      if (widget.isMuted != _jitsiAudioMuted) {
        _jitsiAudioMuted = widget.isMuted;
        try {
          api.callMethod('executeCommand'.toJS, 'toggleAudio'.toJS);
        } catch (_) {}
      }
      final desiredVideoMuted = !widget.isCameraOn;
      if (desiredVideoMuted != _jitsiVideoMuted) {
        _jitsiVideoMuted = desiredVideoMuted;
        try {
          api.callMethod('executeCommand'.toJS, 'toggleVideo'.toJS);
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _disposeJitsiInstance();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgDarkRoot,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(child: HtmlElementView(viewType: _viewType)),
          if (_phase == _StagePhase.loading)
            Positioned.fill(
              child: Container(
                color: AppColors.bgDarkRoot.withValues(alpha: 0.92),
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: AppColors.primary),
                        const SizedBox(height: 16),
                        const Text(
                          'Connecting to Live Video Classroom...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Server: $_activeDomain • Room: $_safeRoomName',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_phase == _StagePhase.error)
            Positioned.fill(
              child: Container(
                color: AppColors.bgDarkRoot.withValues(alpha: 0.96),
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            size: 46,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _errorTitle ?? 'Unable to Connect Video',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage ??
                                'Could not establish a WebRTC connection.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _startMeetingSession,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Retry Connection'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    openUrlInNewTab(_fallbackMeetingUrl),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white38),
                                ),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 16,
                                ),
                                label: const Text('Open in New Tab'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Switch Video Server:',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: kJitsiServerOptions.map((opt) {
                              final selected = opt.domain == _activeDomain;
                              return ActionChip(
                                backgroundColor: selected
                                    ? AppColors.primary.withValues(alpha: 0.25)
                                    : Colors.white10,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primary
                                      : Colors.white24,
                                ),
                                label: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: selected
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                ),
                                onPressed: () => _switchDomain(opt.domain),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (_phase == _StagePhase.connected && _mediaWarning != null)
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Material(
                color: AppColors.error.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _mediaWarning!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _mediaWarning = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
