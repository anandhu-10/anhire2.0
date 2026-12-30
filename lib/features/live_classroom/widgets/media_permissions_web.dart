import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

enum MediaCheckErrorType {
  none,
  insecureContext,
  unsupportedBrowser,
  permissionDenied,
  deviceNotFound,
  deviceBusy,
  overconstrained,
  unknown,
}

class MediaCheckResult {
  final bool ok;
  final bool audioAvailable;
  final bool videoAvailable;
  final MediaCheckErrorType errorType;
  final String? message;

  const MediaCheckResult({
    required this.ok,
    this.audioAvailable = false,
    this.videoAvailable = false,
    this.errorType = MediaCheckErrorType.none,
    this.message,
  });
}

Future<({bool audio, bool video})> _inspectAvailableDevices() async {
  try {
    final devicesAny = await web.window.navigator.mediaDevices
        .enumerateDevices()
        .toDart;
    final devices = devicesAny.toDart;
    bool hasAudio = false;
    bool hasVideo = false;
    for (final d in devices) {
      if (d.kind == 'audioinput') hasAudio = true;
      if (d.kind == 'videoinput') hasVideo = true;
    }
    return (audio: hasAudio, video: hasVideo);
  } catch (_) {
    return (audio: true, video: true);
  }
}

Future<MediaCheckResult> probeAndRequestMedia({
  required bool audio,
  required bool video,
}) async {
  if (!audio && !video) {
    return const MediaCheckResult(ok: true);
  }

  final host = web.window.location.hostname;
  final isLocalhost = host == 'localhost' || host == '127.0.0.1';
  if (!web.window.isSecureContext && !isLocalhost) {
    return const MediaCheckResult(
      ok: false,
      errorType: MediaCheckErrorType.insecureContext,
      message:
          'Camera and microphone require an HTTPS connection. Please open ANHIRE over HTTPS.',
    );
  }

  // Verify navigator.mediaDevices exists in JS runtime
  final navObj = globalContext['navigator'] as JSObject?;
  if (navObj == null || !navObj.has('mediaDevices')) {
    return const MediaCheckResult(
      ok: false,
      errorType: MediaCheckErrorType.unsupportedBrowser,
      message:
          'Your browser does not support WebRTC media devices. Please use Chrome, Edge, Firefox, or Safari on HTTPS.',
    );
  }

  final devices = await _inspectAvailableDevices();
  if (audio && !devices.audio && video && !devices.video) {
    return const MediaCheckResult(
      ok: false,
      audioAvailable: false,
      videoAvailable: false,
      errorType: MediaCheckErrorType.deviceNotFound,
      message: 'No microphone or camera was detected on this device.',
    );
  }
  if (video && !devices.video && !audio) {
    return MediaCheckResult(
      ok: false,
      audioAvailable: devices.audio,
      videoAvailable: false,
      errorType: MediaCheckErrorType.deviceNotFound,
      message: 'No camera device was detected on this device.',
    );
  }
  if (audio && !devices.audio && !video) {
    return MediaCheckResult(
      ok: false,
      audioAvailable: false,
      videoAvailable: devices.video,
      errorType: MediaCheckErrorType.deviceNotFound,
      message: 'No microphone was detected on this device.',
    );
  }

  try {
    final constraints = <String, Object?>{
      'audio': audio,
      'video': video
          ? <String, Object?>{
              'facingMode': 'user',
              'width': <String, Object?>{'ideal': 1280},
              'height': <String, Object?>{'ideal': 720},
            }
          : false,
    }.jsify() as web.MediaStreamConstraints;

    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(constraints)
        .toDart;

    final tracks = stream.getTracks().toDart;
    bool gotAudio = false;
    bool gotVideo = false;
    for (final track in tracks) {
      if (track.kind == 'audio') gotAudio = true;
      if (track.kind == 'video') gotVideo = true;
      // Release hardware immediately so Jitsi iframe can acquire it cleanly
      // (especially important on Android Chrome where camera cannot be opened twice).
      track.stop();
    }

    return MediaCheckResult(
      ok: true,
      audioAvailable: gotAudio || devices.audio,
      videoAvailable: gotVideo || devices.video,
    );
  } catch (e) {
    final errStr = e.toString();
    String errName = '';
    try {
      final jsErr = e as JSObject;
      if (jsErr.has('name')) {
        errName = (jsErr['name'] as JSString?)?.toDart ?? '';
      }
    } catch (_) {}

    final combined = '$errName $errStr';
    if (combined.contains('NotAllowedError') ||
        combined.contains('PermissionDenied') ||
        combined.contains('Permission denied')) {
      final target = video && audio
          ? 'Camera and microphone'
          : (video ? 'Camera' : 'Microphone');
      return MediaCheckResult(
        ok: false,
        audioAvailable: devices.audio,
        videoAvailable: devices.video,
        errorType: MediaCheckErrorType.permissionDenied,
        message:
            '$target permission was denied. Allow access in your browser address bar site settings, then try again.',
      );
    }

    if (combined.contains('NotFoundError') ||
        combined.contains('DevicesNotFound')) {
      final target = video && audio
          ? 'camera or microphone'
          : (video ? 'camera' : 'microphone');
      return MediaCheckResult(
        ok: false,
        audioAvailable: devices.audio,
        videoAvailable: devices.video,
        errorType: MediaCheckErrorType.deviceNotFound,
        message:
            'No $target was found on this device. Connect a device and retry.',
      );
    }

    if (combined.contains('NotReadableError') ||
        combined.contains('TrackStartError')) {
      return MediaCheckResult(
        ok: false,
        audioAvailable: devices.audio,
        videoAvailable: devices.video,
        errorType: MediaCheckErrorType.deviceBusy,
        message:
            'Your camera or microphone is already being used by another app or tab. Close it and retry.',
      );
    }

    if (combined.contains('OverconstrainedError')) {
      return MediaCheckResult(
        ok: false,
        audioAvailable: devices.audio,
        videoAvailable: devices.video,
        errorType: MediaCheckErrorType.overconstrained,
        message:
            'Camera resolution constraints could not be matched by your hardware.',
      );
    }

    if (combined.contains('SecurityError')) {
      return const MediaCheckResult(
        ok: false,
        errorType: MediaCheckErrorType.insecureContext,
        message:
            'Browser security policy blocked media access. Ensure you are using HTTPS.',
      );
    }

    return MediaCheckResult(
      ok: false,
      audioAvailable: devices.audio,
      videoAvailable: devices.video,
      errorType: MediaCheckErrorType.unknown,
      message: 'Could not initialize media devices: $errStr',
    );
  }
}

void openUrlInNewTab(String url) {
  web.window.open(url, '_blank');
}
