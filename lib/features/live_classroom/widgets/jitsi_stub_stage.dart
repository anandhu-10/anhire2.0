import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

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

class JitsiClassroomStage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgDarkRoot,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Live Video Room: $roomName',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Server: $domain\nConnected as $displayName (${isTeacher ? "Host Teacher" : "Student"})\nMic: ${isMuted ? "Muted" : "Live"} • Camera: ${isCameraOn ? "On" : "Off"}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
