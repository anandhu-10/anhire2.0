import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/user_provider.dart';
import '../widgets/jitsi_stage.dart';
import '../widgets/media_permissions.dart';

final _classStreamProvider =
    StreamProvider.family<ClassSessionModel?, String>((ref, classId) {
  return ref.watch(portalRepositoryProvider).streamClassById(classId);
});

final _classMessagesProvider =
    StreamProvider.family<List<ClassroomMessageModel>, String>((ref, classId) {
  return ref.watch(portalRepositoryProvider).streamClassMessages(classId);
});

final _classParticipantsProvider =
    StreamProvider.family<List<ClassroomParticipantModel>, String>(
  (ref, classId) {
    return ref.watch(portalRepositoryProvider).streamClassParticipants(classId);
  },
);

class LiveClassroomScreen extends ConsumerStatefulWidget {
  final String classId;

  const LiveClassroomScreen({super.key, required this.classId});

  @override
  ConsumerState<LiveClassroomScreen> createState() =>
      _LiveClassroomScreenState();
}

class _LiveClassroomScreenState extends ConsumerState<LiveClassroomScreen>
    with SingleTickerProviderStateMixin {
  final _chatController = TextEditingController();
  final GlobalKey _jitsiStageKey = GlobalKey();
  late TabController _sideTabController;

  bool _isJoining = true;
  bool _hasJoined = false;
  bool _joinInFlight = false;
  String? _joinError;
  String? _meetingId;
  String? _mediaError;
  String _jitsiDomain = kJitsiServerOptions.first.domain;
  AppUserModel? _joinedUser;

  bool _isMuted = true;
  bool _isCameraOn = false;
  bool _mediaInitialized = false;
  bool _isTogglingMedia = false;

  @override
  void initState() {
    super.initState();
    _sideTabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userAsync = ref.read(appUserProvider);
      if (!userAsync.isLoading) {
        _joinClass(userAsync.value);
      }
    });
  }

  Future<void> _joinClass([AppUserModel? resolvedUser]) async {
    if (_joinInFlight || _hasJoined) return;
    final appUser = resolvedUser ?? ref.read(appUserProvider).value;
    if (appUser == null) {
      if (mounted) {
        setState(() {
          _isJoining = false;
          _joinError = 'User session not found. Please sign in again.';
        });
      }
      return;
    }

    _joinInFlight = true;
    _joinedUser = appUser;
    if (mounted && !_isJoining) {
      setState(() {
        _isJoining = true;
        _joinError = null;
      });
    }

    if (!_mediaInitialized) {
      final isTeacher = appUser.role == UserRole.teacher;
      _isMuted = !isTeacher;
      _isCameraOn = isTeacher; // Camera disabled by default for students
      _mediaInitialized = true;

      if (isTeacher) {
        final probe = await probeAndRequestMedia(audio: true, video: true);
        if (!probe.ok && mounted) {
          _isMuted = !probe.audioAvailable;
          _isCameraOn = probe.videoAvailable;
          _mediaError = probe.message;
        }
      }
    }

    try {
      final meetingId = await ref
          .read(portalRepositoryProvider)
          .joinLiveClass(classId: widget.classId, user: appUser);
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _hasJoined = true;
        _meetingId = meetingId;
      });
      await ref.read(portalRepositoryProvider).updateParticipantMediaState(
            classId: widget.classId,
            uid: appUser.uid,
            isMuted: _isMuted,
            isCameraOn: _isCameraOn,
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _joinError = e.toString();
      });
    } finally {
      _joinInFlight = false;
    }
  }

  Future<void> _leaveClassroom() async {
    final appUser = _joinedUser ?? ref.read(appUserProvider).value;
    if (_hasJoined) {
      _hasJoined = false;
      try {
        if (appUser != null) {
          await ref.read(portalRepositoryProvider).leaveLiveClass(
                classId: widget.classId,
                uid: appUser.uid,
              );
        }
      } catch (_) {}
    }
    if (!mounted) return;
    if (appUser?.role == UserRole.teacher) {
      context.go('/teacher/classes');
    } else if (appUser?.role == UserRole.admin) {
      context.go('/admin/classes');
    } else {
      context.go('/classes');
    }
  }

  Future<void> _endMeeting() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'End Live Class',
      message:
          'Ending this meeting will disconnect all students and finalize attendance durations. Continue?',
      confirmLabel: 'End Meeting',
      confirmColor: AppColors.error,
    );
    if (!confirmed) return;

    try {
      await ref.read(portalRepositoryProvider).endLiveClass(widget.classId);
      _hasJoined = false;
      if (mounted) {
        context.go('/teacher/classes');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error ending class: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _toggleMute(bool canSpeak) async {
    if (_isTogglingMedia) return;
    if (!canSpeak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your microphone has been muted by the teacher.'),
        ),
      );
      return;
    }
    final appUser = _joinedUser ?? ref.read(appUserProvider).value;
    if (appUser == null) return;

    final nextMuted = !_isMuted;
    _isTogglingMedia = true;
    try {
      if (!nextMuted) {
        final check = await probeAndRequestMedia(audio: true, video: false);
        if (!check.ok) {
          if (mounted) {
            setState(() => _mediaError = check.message);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(check.message ?? 'Microphone unavailable.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _isMuted = nextMuted;
        if (!nextMuted) _mediaError = null;
      });
      await ref.read(portalRepositoryProvider).updateParticipantMediaState(
            classId: widget.classId,
            uid: appUser.uid,
            isMuted: nextMuted,
          );
    } finally {
      _isTogglingMedia = false;
    }
  }

  Future<void> _toggleCamera() async {
    if (_isTogglingMedia) return;
    final appUser = _joinedUser ?? ref.read(appUserProvider).value;
    if (appUser == null) return;

    final nextCam = !_isCameraOn;
    _isTogglingMedia = true;
    try {
      if (nextCam) {
        final check = await probeAndRequestMedia(audio: false, video: true);
        if (!check.ok) {
          if (mounted) {
            setState(() => _mediaError = check.message);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(check.message ?? 'Camera unavailable.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _isCameraOn = nextCam;
        if (nextCam) _mediaError = null;
      });
      await ref.read(portalRepositoryProvider).updateParticipantMediaState(
            classId: widget.classId,
            uid: appUser.uid,
            isCameraOn: nextCam,
          );
    } finally {
      _isTogglingMedia = false;
    }
  }

  Future<void> _retryMediaPermissions() async {
    final check = await probeAndRequestMedia(audio: true, video: true);
    if (!mounted) return;
    if (check.ok) {
      setState(() => _mediaError = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Camera and microphone permissions granted.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      setState(() => _mediaError = check.message);
    }
  }

  void _handleJitsiMediaStateChanged({bool? isMuted, bool? isCameraOn}) {
    if (!mounted) return;
    final changedMute = isMuted != null && isMuted != _isMuted;
    final changedCam = isCameraOn != null && isCameraOn != _isCameraOn;
    if (!changedMute && !changedCam) return;

    setState(() {
      if (isMuted != null) _isMuted = isMuted;
      if (isCameraOn != null) _isCameraOn = isCameraOn;
    });

    final uid = (_joinedUser ?? ref.read(appUserProvider).value)?.uid;
    if (uid != null && _hasJoined) {
      ref.read(portalRepositoryProvider).updateParticipantMediaState(
            classId: widget.classId,
            uid: uid,
            isMuted: isMuted,
            isCameraOn: isCameraOn,
          );
    }
  }

  Future<void> _sendMessage() async {
    final appUser = _joinedUser ?? ref.read(appUserProvider).value;
    final text = _chatController.text.trim();
    if (appUser == null || text.isEmpty) return;

    _chatController.clear();
    await ref.read(portalRepositoryProvider).sendClassMessage(
          classId: widget.classId,
          senderId: appUser.uid,
          senderName: appUser.name.isNotEmpty ? appUser.name : appUser.email,
          senderRole: appUser.role.value,
          text: text,
        );
  }

  @override
  void dispose() {
    _chatController.dispose();
    _sideTabController.dispose();
    if (_hasJoined) {
      final uid = _joinedUser?.uid;
      if (uid != null) {
        ref
            .read(portalRepositoryProvider)
            .leaveLiveClass(classId: widget.classId, uid: uid)
            .catchError((_) {});
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appUserAsync = ref.watch(appUserProvider);
    final appUser = appUserAsync.value;
    if (!appUserAsync.isLoading &&
        !_hasJoined &&
        !_joinInFlight &&
        _joinError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _joinClass(appUser);
      });
    }

    final classAsync = ref.watch(_classStreamProvider(widget.classId));
    final participantsAsync =
        ref.watch(_classParticipantsProvider(widget.classId));
    final messagesAsync = ref.watch(_classMessagesProvider(widget.classId));

    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 960;

    if (_isJoining) {
      return Scaffold(
        backgroundColor: context.appRootBg,
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text('Verifying enrollment, capacity & joining live classroom...'),
            ],
          ),
        ),
      );
    }

    if (_joinError != null) {
      return Scaffold(
        backgroundColor: context.appRootBg,
        appBar: AppBar(title: const Text('Live Classroom')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: EmptyStateCard(
                icon: Icons.meeting_room_outlined,
                title: 'Unable to Join Classroom',
                subtitle: _joinError!,
                action: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _joinError = null);
                        _joinClass();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _leaveClassroom,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Go Back'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return classAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        body: Center(child: Text('Error loading class: $err')),
      ),
      data: (session) {
        if (session == null) {
          return Scaffold(
            body: Center(
              child: EmptyStateCard(
                icon: Icons.error_outline,
                title: 'Class Not Found',
                subtitle: 'This classroom session no longer exists.',
                action: ElevatedButton(
                  onPressed: _leaveClassroom,
                  child: const Text('Return'),
                ),
              ),
            ),
          );
        }

        if (session.status == 'completed' || session.status == 'cancelled') {
          return Scaffold(
            backgroundColor: context.appRootBg,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: EmptyStateCard(
                    icon: Icons.event_available_rounded,
                    title: session.status == 'completed'
                        ? 'Class Session Ended'
                        : 'Class Cancelled',
                    subtitle:
                        '${session.title} has ${session.status}. Your attendance has been recorded.',
                    action: ElevatedButton.icon(
                      onPressed: _leaveClassroom,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Return to Classes'),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final isTeacherHost =
            appUser?.role == UserRole.teacher && session.teacherId == appUser?.uid;
        final participants = participantsAsync.value ?? [];
        final messages = messagesAsync.value ?? [];

        final myParticipant = participants
            .where((p) => p.uid == appUser?.uid)
            .cast<ClassroomParticipantModel?>()
            .firstWhere((p) => p != null, orElse: () => null);
        final canSpeak = isTeacherHost || (myParticipant?.canSpeak ?? true);
        final effectiveMuted = !canSpeak ? true : _isMuted;

        final roomName = _meetingId ?? session.meetingId;
        final displayName =
            appUser?.name.isNotEmpty == true ? appUser!.name : 'Participant';

        return Scaffold(
          backgroundColor: context.appRootBg,
          body: Column(
            children: [
              // Top Classroom Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  border: Border(
                    bottom: BorderSide(color: context.appBorder),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: AppColors.error),
                          SizedBox(width: 5),
                          Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: context.appTextPrimary,
                            ),
                          ),
                          Text(
                            '${session.subjectName.isNotEmpty ? session.subjectName : "Live Session"} • Host: ${session.teacherName.isNotEmpty ? session.teacherName : "Teacher"} • ${participants.length}/${session.maxParticipants} joined',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isTeacherHost) ...[
                      ElevatedButton.icon(
                        onPressed: _endMeeting,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.call_end_rounded, size: 18),
                        label: const Text('End Class'),
                      ),
                    ] else ...[
                      OutlinedButton.icon(
                        onPressed: _leaveClassroom,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                        ),
                        icon: const Icon(Icons.exit_to_app_rounded, size: 18),
                        label: const Text('Leave'),
                      ),
                    ],
                  ],
                ),
              ),

              // Main Stage + Chat/Participants
              Expanded(
                child: isDesktop
                    ? Row(
                        children: [
                          Expanded(
                            flex: 7,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: JitsiClassroomStage(
                                      key: _jitsiStageKey,
                                      roomName: roomName,
                                      displayName: displayName,
                                      isTeacher: isTeacherHost,
                                      isMuted: effectiveMuted,
                                      isCameraOn: _isCameraOn,
                                      domain: _jitsiDomain,
                                      onMediaStateChanged:
                                          _handleJitsiMediaStateChanged,
                                      onDomainChanged: (d) =>
                                          setState(() => _jitsiDomain = d),
                                      onError: (msg) {
                                        if (mounted) {
                                          setState(() => _mediaError = msg);
                                        }
                                      },
                                      onConferenceClosed: _leaveClassroom,
                                    ),
                                  ),
                                  if (_mediaError != null) ...[
                                    const SizedBox(height: 8),
                                    _MediaErrorBanner(
                                      message: _mediaError!,
                                      onRetry: _retryMediaPermissions,
                                      onDismiss: () =>
                                          setState(() => _mediaError = null),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  _MediaControlsBar(
                                    isTeacher: isTeacherHost,
                                    isMuted: effectiveMuted,
                                    isCameraOn: _isCameraOn,
                                    canSpeak: canSpeak,
                                    description: session.description,
                                    onToggleMute: () => _toggleMute(canSpeak),
                                    onToggleCamera: _toggleCamera,
                                    onLeave: _leaveClassroom,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            width: 340,
                            decoration: BoxDecoration(
                              color: context.appSurface,
                              border: Border(
                                left: BorderSide(color: context.appBorder),
                              ),
                            ),
                            child: _ClassroomSidePanel(
                              tabController: _sideTabController,
                              participants: participants,
                              messages: messages,
                              chatController: _chatController,
                              isTeacherHost: isTeacherHost,
                              currentUserId: appUser?.uid ?? '',
                              onSendMessage: _sendMessage,
                              onToggleStudentMic: (p) {
                                ref
                                    .read(portalRepositoryProvider)
                                    .updateParticipantMediaState(
                                      classId: widget.classId,
                                      uid: p.uid,
                                      canSpeak: !p.canSpeak,
                                      isMuted: p.canSpeak,
                                    );
                              },
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: JitsiClassroomStage(
                                key: _jitsiStageKey,
                                roomName: roomName,
                                displayName: displayName,
                                isTeacher: isTeacherHost,
                                isMuted: effectiveMuted,
                                isCameraOn: _isCameraOn,
                                domain: _jitsiDomain,
                                onMediaStateChanged:
                                    _handleJitsiMediaStateChanged,
                                onDomainChanged: (d) =>
                                    setState(() => _jitsiDomain = d),
                                onError: (msg) {
                                  if (mounted) {
                                    setState(() => _mediaError = msg);
                                  }
                                },
                                onConferenceClosed: _leaveClassroom,
                              ),
                            ),
                          ),
                          if (_mediaError != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                              child: _MediaErrorBanner(
                                message: _mediaError!,
                                onRetry: _retryMediaPermissions,
                                onDismiss: () =>
                                    setState(() => _mediaError = null),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: _MediaControlsBar(
                              isTeacher: isTeacherHost,
                              isMuted: effectiveMuted,
                              isCameraOn: _isCameraOn,
                              canSpeak: canSpeak,
                              description: session.description,
                              onToggleMute: () => _toggleMute(canSpeak),
                              onToggleCamera: _toggleCamera,
                              onLeave: _leaveClassroom,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            flex: 4,
                            child: Container(
                              decoration: BoxDecoration(
                                color: context.appSurface,
                                border: Border(
                                  top: BorderSide(color: context.appBorder),
                                ),
                              ),
                              child: _ClassroomSidePanel(
                                tabController: _sideTabController,
                                participants: participants,
                                messages: messages,
                                chatController: _chatController,
                                isTeacherHost: isTeacherHost,
                                currentUserId: appUser?.uid ?? '',
                                onSendMessage: _sendMessage,
                                onToggleStudentMic: (p) {
                                  ref
                                      .read(portalRepositoryProvider)
                                      .updateParticipantMediaState(
                                        classId: widget.classId,
                                        uid: p.uid,
                                        canSpeak: !p.canSpeak,
                                        isMuted: p.canSpeak,
                                      );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MediaControlsBar extends StatelessWidget {
  final bool isTeacher;
  final bool isMuted;
  final bool isCameraOn;
  final bool canSpeak;
  final String description;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleCamera;
  final VoidCallback onLeave;

  const _MediaControlsBar({
    required this.isTeacher,
    required this.isMuted,
    required this.isCameraOn,
    required this.canSpeak,
    required this.description,
    required this.onToggleMute,
    required this.onToggleCamera,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final muteBtn = ElevatedButton.icon(
      onPressed: onToggleMute,
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isMuted ? AppColors.error.withValues(alpha: 0.14) : AppColors.primary,
        foregroundColor: isMuted ? AppColors.error : Colors.white,
      ),
      icon: Icon(isMuted ? Icons.mic_off_rounded : Icons.mic_rounded, size: 18),
      label: Text(
        !canSpeak
            ? 'Muted by Teacher'
            : (isMuted ? 'Unmute Mic' : 'Mic On'),
      ),
    );

    final camBtn = OutlinedButton.icon(
      onPressed: onToggleCamera,
      icon: Icon(
        isCameraOn ? Icons.videocam_rounded : Icons.videocam_off_outlined,
        size: 18,
      ),
      label: Text(
        isCameraOn
            ? 'Camera On'
            : (isTeacher ? 'Camera Off' : 'Camera Off (Optional)'),
      ),
    );

    final leaveBtn = TextButton.icon(
      onPressed: onLeave,
      icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.error),
      label: const Text(
        'Leave Classroom',
        style: TextStyle(color: AppColors.error),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 680) {
            return SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [muteBtn, camBtn, leaveBtn],
              ),
            );
          }
          return Row(
            children: [
              muteBtn,
              const SizedBox(width: 10),
              camBtn,
              const SizedBox(width: 14),
              if (description.isNotEmpty)
                Expanded(
                  child: Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: context.appTextMuted),
                  ),
                )
              else
                const Spacer(),
              leaveBtn,
            ],
          );
        },
      ),
    );
  }
}

class _ClassroomSidePanel extends StatelessWidget {
  final TabController tabController;
  final List<ClassroomParticipantModel> participants;
  final List<ClassroomMessageModel> messages;
  final TextEditingController chatController;
  final bool isTeacherHost;
  final String currentUserId;
  final VoidCallback onSendMessage;
  final ValueChanged<ClassroomParticipantModel> onToggleStudentMic;

  const _ClassroomSidePanel({
    required this.tabController,
    required this.participants,
    required this.messages,
    required this.chatController,
    required this.isTeacherHost,
    required this.currentUserId,
    required this.onSendMessage,
    required this.onToggleStudentMic,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: context.appTextSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Chat (${messages.length})'),
            Tab(text: 'Participants (${participants.length})'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [
              // Chat Tab
              Column(
                children: [
                  Expanded(
                    child: messages.isEmpty
                        ? Center(
                            child: Text(
                              'No chat messages yet.\nSay hello to the class!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.appTextMuted,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: messages.length,
                            itemBuilder: (ctx, i) {
                              final msg = messages[i];
                              final isMine = msg.senderId == currentUserId;
                              final isTeacherMsg = msg.senderRole == 'teacher';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isMine
                                        ? AppColors.primary.withValues(alpha: 0.1)
                                        : context.appSurfaceAlt,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: context.appBorder),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              msg.senderName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: isTeacherMsg
                                                    ? AppColors.primary
                                                    : context.appTextPrimary,
                                              ),
                                            ),
                                          ),
                                          if (isTeacherMsg) ...[
                                            const SizedBox(width: 6),
                                            const StatusBadge(
                                              label: 'TEACHER',
                                              color: AppColors.primary,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        msg.text,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: context.appTextPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: chatController,
                            decoration: const InputDecoration(
                              hintText: 'Send a message...',
                              isDense: true,
                            ),
                            onSubmitted: (_) => onSendMessage(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: onSendMessage,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Participants Tab
              participants.isEmpty
                  ? Center(
                      child: Text(
                        'Waiting for participants...',
                        style: TextStyle(color: context.appTextMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: participants.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final p = participants[i];
                        final isTeacher = p.role == 'teacher';
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: context.appSurfaceAlt,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: isTeacher
                                    ? AppColors.primary
                                    : AppColors.secondary,
                                child: Text(
                                  p.name.isNotEmpty
                                      ? p.name[0].toUpperCase()
                                      : 'P',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: context.appTextPrimary,
                                      ),
                                    ),
                                    Text(
                                      isTeacher ? 'Host Teacher' : 'Student',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.appTextMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                p.isMuted || !p.canSpeak
                                    ? Icons.mic_off_rounded
                                    : Icons.mic_rounded,
                                size: 18,
                                color: p.isMuted || !p.canSpeak
                                    ? AppColors.error
                                    : AppColors.success,
                              ),
                              if (isTeacherHost && !isTeacher) ...[
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: p.canSpeak
                                      ? 'Mute student mic'
                                      : 'Allow student to speak',
                                  icon: Icon(
                                    p.canSpeak
                                        ? Icons.volume_off_outlined
                                        : Icons.record_voice_over_outlined,
                                    size: 18,
                                  ),
                                  onPressed: () => onToggleStudentMic(p),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MediaErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _MediaErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.mic_off_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: context.appTextPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry Permissions'),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 16),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
