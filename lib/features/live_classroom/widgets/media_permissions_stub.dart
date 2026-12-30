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

Future<MediaCheckResult> probeAndRequestMedia({
  required bool audio,
  required bool video,
}) async {
  return MediaCheckResult(
    ok: true,
    audioAvailable: audio,
    videoAvailable: video,
  );
}

void openUrlInNewTab(String url) {}
