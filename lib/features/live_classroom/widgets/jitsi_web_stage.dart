import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../../core/constants/app_colors.dart';

class JitsiClassroomStage extends StatefulWidget {
  final String roomName;
  final String displayName;
  final bool isTeacher;
  final bool isMuted;
  final bool isCameraOn;

  const JitsiClassroomStage({
    super.key,
    required this.roomName,
    required this.displayName,
    required this.isTeacher,
    required this.isMuted,
    required this.isCameraOn,
  });

  @override
  State<JitsiClassroomStage> createState() => _JitsiClassroomStageState();
}

class _JitsiClassroomStageState extends State<JitsiClassroomStage> {
  late final String _viewType;
  JSObject? _jitsiApi;
  bool _prevMuted = true;
  bool _prevCameraOn = false;

  @override
  void initState() {
    super.initState();
    _prevMuted = widget.isMuted;
    _prevCameraOn = widget.isCameraOn;
    _viewType =
        'anhire-jitsi-${widget.roomName}-${DateTime.now().millisecondsSinceEpoch}';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final container =
          web.document.createElement('div') as web.HTMLDivElement;
      container.id = 'jitsi-container-$viewId';
      container.style.width = '100%';
      container.style.height = '100%';
      container.style.borderRadius = '12px';
      container.style.overflow = 'hidden';
      container.style.backgroundColor = '#0C131F';

      final hasApi = globalContext.has('JitsiMeetExternalAPI');
      if (hasApi) {
        try {
          final ctor =
              globalContext['JitsiMeetExternalAPI'] as JSFunction;
          final options = <String, Object?>{
            'roomName': widget.roomName,
            'parentNode': container,
            'width': '100%',
            'height': '100%',
            'userInfo': {'displayName': widget.displayName},
            'configOverwrite': {
              'startWithAudioMuted': widget.isMuted,
              'startWithVideoMuted': !widget.isCameraOn,
              'prejoinPageEnabled': false,
              'disableDeepLinking': true,
              'toolbarButtons': [
                'microphone',
                if (widget.isTeacher) 'camera',
                'desktop',
                'raisehand',
                'tileview',
                'fullscreen',
              ],
            },
            'interfaceConfigOverwrite': {
              'SHOW_JITSI_WATERMARK': false,
              'SHOW_WATERMARK_FOR_GUESTS': false,
            },
          }.jsify();

          _jitsiApi = ctor.callAsConstructor<JSObject>(
            'meet.jit.si'.toJS,
            options,
          );
          return container;
        } catch (_) {
          // Fall back to direct iframe below
        }
      }

      final iframe =
          web.document.createElement('iframe') as web.HTMLIFrameElement;
      final encodedName = Uri.encodeComponent(widget.displayName);
      final safeRoom = Uri.encodeComponent(widget.roomName);
      iframe.src =
          'https://meet.jit.si/$safeRoom#userInfo.displayName="$encodedName"&config.startWithAudioMuted=${widget.isMuted}&config.startWithVideoMuted=${!widget.isCameraOn}&config.prejoinPageEnabled=false';
      iframe.style.width = '100%';
      iframe.style.height = '100%';
      iframe.style.border = 'none';
      iframe.allow =
          'camera; microphone; fullscreen; display-capture; autoplay';
      container.appendChild(iframe);
      return container;
    });
  }

  @override
  void didUpdateWidget(covariant JitsiClassroomStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_jitsiApi != null) {
      if (widget.isMuted != _prevMuted) {
        _prevMuted = widget.isMuted;
        try {
          _jitsiApi!.callMethod('executeCommand'.toJS, 'toggleAudio'.toJS);
        } catch (_) {}
      }
      if (widget.isCameraOn != _prevCameraOn) {
        _prevCameraOn = widget.isCameraOn;
        try {
          _jitsiApi!.callMethod('executeCommand'.toJS, 'toggleVideo'.toJS);
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    try {
      _jitsiApi?.callMethod('dispose'.toJS);
    } catch (_) {}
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
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
