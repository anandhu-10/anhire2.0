import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../providers/teacher_provider.dart';

class TeacherClassesScreen extends ConsumerStatefulWidget {
  const TeacherClassesScreen({super.key});

  @override
  ConsumerState<TeacherClassesScreen> createState() =>
      _TeacherClassesScreenState();
}

class _TeacherClassesScreenState extends ConsumerState<TeacherClassesScreen> {
  String _statusFilter = 'all';

  Future<void> _openScheduleDialog({
    required List<SubjectModel> assignedSubjects,
    ClassSessionModel? existing,
  }) async {
    if (assignedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No subjects assigned. Contact Admin first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final appUser = ref.read(appUserProvider).value;
    if (appUser == null) return;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final durationCtrl = TextEditingController(
      text: (existing?.duration ?? 60).toString(),
    );
    final capacityCtrl = TextEditingController(
      text: (existing?.maxParticipants ?? 50).toString(),
    );

    String selectedSubjectId =
        existing?.subjectId ?? assignedSubjects.first.subjectId;
    DateTime scheduledDate = existing?.scheduledAt ??
        DateTime.now().add(const Duration(hours: 1));
    TimeOfDay scheduledTime = TimeOfDay.fromDateTime(scheduledDate);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Text(
              existing == null ? 'Schedule New Live Class' : 'Update Class',
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: assignedSubjects.any(
                                (s) => s.subjectId == selectedSubjectId)
                            ? selectedSubjectId
                            : assignedSubjects.first.subjectId,
                        decoration: const InputDecoration(labelText: 'Subject'),
                        items: assignedSubjects
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.subjectId,
                                child: Text(
                                  s.subjectName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => selectedSubjectId = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Class Topic / Title',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description / Agenda',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: scheduledDate,
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 1)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setDialogState(() => scheduledDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              scheduledDate.toString().substring(0, 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: scheduledTime,
                              );
                              if (picked != null) {
                                setDialogState(() => scheduledTime = picked);
                              }
                            },
                            icon: const Icon(Icons.access_time, size: 16),
                            label: Text(scheduledTime.format(ctx)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: durationCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Duration (minutes)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: capacityCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Max Participants',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final subj = assignedSubjects.firstWhere(
                    (s) => s.subjectId == selectedSubjectId,
                  );
                  final combinedDate = DateTime(
                    scheduledDate.year,
                    scheduledDate.month,
                    scheduledDate.day,
                    scheduledTime.hour,
                    scheduledTime.minute,
                  );
                  final duration =
                      int.tryParse(durationCtrl.text.trim()) ?? 60;
                  final capacity =
                      int.tryParse(capacityCtrl.text.trim()) ?? 50;

                  final session = ClassSessionModel(
                    classId: existing?.classId ?? '',
                    subjectId: subj.subjectId,
                    subjectName: subj.subjectName,
                    teacherId: appUser.uid,
                    teacherName: appUser.name,
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    scheduledAt: combinedDate,
                    duration: duration.clamp(10, 300),
                    status: existing?.status ?? 'scheduled',
                    meetingId: existing?.meetingId ?? '',
                    maxParticipants: capacity.clamp(2, 500),
                  );

                  await ref
                      .read(portalRepositoryProvider)
                      .createOrUpdateClass(session);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(existing == null ? 'Schedule Class' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _startAndJoinClass(ClassSessionModel session) async {
    try {
      await ref.read(portalRepositoryProvider).startLiveClass(session.classId);
      if (mounted) {
        context.go('/classroom/${session.classId}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start class: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _endClass(ClassSessionModel session) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'End Live Class',
      message: 'End "${session.title}" and finalize student attendance?',
      confirmLabel: 'End Class',
      confirmColor: AppColors.error,
    );
    if (!confirmed) return;

    try {
      await ref.read(portalRepositoryProvider).endLiveClass(session.classId);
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

  Future<void> _cancelClass(ClassSessionModel session) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel Scheduled Class',
      message: 'Cancel "${session.title}"? Enrolled students will see it as cancelled.',
      confirmLabel: 'Cancel Class',
      confirmColor: AppColors.error,
    );
    if (!confirmed) return;
    await ref.read(portalRepositoryProvider).cancelClass(session.classId);
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(teacherAssignedSubjectsProvider).value ?? [];
    final classesAsync = ref.watch(teacherClassesProvider);

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage Classes & Live Classroom',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Schedule classes for your assigned subjects, start live video sessions, and track capacity',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _openScheduleDialog(assignedSubjects: subjects),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Schedule New Class'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['all', 'live', 'scheduled', 'completed', 'cancelled']
                      .map((status) {
                    return ChoiceChip(
                      label: Text(status.toUpperCase()),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                classesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (e, _) => EmptyStateCard(
                    icon: Icons.error_outline,
                    title: 'Failed to load classes',
                    subtitle: e.toString(),
                  ),
                  data: (allClasses) {
                    final filtered = _statusFilter == 'all'
                        ? allClasses
                        : allClasses
                            .where((c) => c.status == _statusFilter)
                            .toList();

                    if (filtered.isEmpty) {
                      return EmptyStateCard(
                        icon: Icons.video_call_outlined,
                        title: 'No Classes Found',
                        subtitle:
                            'Schedule a new live class for one of your assigned subjects.',
                        action: ElevatedButton.icon(
                          onPressed: () =>
                              _openScheduleDialog(assignedSubjects: subjects),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Schedule Class'),
                        ),
                      );
                    }

                    return Column(
                      children: filtered.map((c) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AppCard(
                            borderColor: c.isLive
                                ? AppColors.error.withValues(alpha: 0.45)
                                : null,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final details = Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          c.title,
                                          style: GoogleFonts.inter(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: context.appTextPrimary,
                                          ),
                                        ),
                                        StatusBadge.fromStatus(c.status),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${c.subjectName} • ${c.scheduledAt.toLocal().toString().substring(0, 16)} • ${c.duration} mins • Capacity: ${c.activeParticipantsCount}/${c.maxParticipants}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: context.appTextSecondary,
                                      ),
                                    ),
                                    if (c.description.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        c.description,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.appTextMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                                final actions = Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (c.isScheduled) ...[
                                      ElevatedButton.icon(
                                        onPressed: () => _startAndJoinClass(c),
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Start Class'),
                                      ),
                                      OutlinedButton(
                                        onPressed: () => _openScheduleDialog(
                                          assignedSubjects: subjects,
                                          existing: c,
                                        ),
                                        child: const Text('Edit'),
                                      ),
                                      TextButton(
                                        onPressed: () => _cancelClass(c),
                                        child: const Text(
                                          'Cancel',
                                          style:
                                              TextStyle(color: AppColors.error),
                                        ),
                                      ),
                                    ],
                                    if (c.isLive) ...[
                                      ElevatedButton.icon(
                                        onPressed: () => context.go(
                                          '/classroom/${c.classId}',
                                        ),
                                        icon: const Icon(
                                          Icons.videocam_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Enter Classroom'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () => _endClass(c),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                          side: const BorderSide(
                                            color: AppColors.error,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.call_end_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('End Class'),
                                      ),
                                    ],
                                  ],
                                );
                                if (constraints.maxWidth >= 760) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: details),
                                      const SizedBox(width: 14),
                                      actions,
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    details,
                                    const SizedBox(height: 12),
                                    actions,
                                  ],
                                );
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
