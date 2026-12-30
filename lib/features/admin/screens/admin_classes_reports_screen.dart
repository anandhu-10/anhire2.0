import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/admin_portal_provider.dart';

class AdminClassesReportsScreen extends ConsumerStatefulWidget {
  const AdminClassesReportsScreen({super.key});

  @override
  ConsumerState<AdminClassesReportsScreen> createState() =>
      _AdminClassesReportsScreenState();
}

class _AdminClassesReportsScreenState
    extends ConsumerState<AdminClassesReportsScreen> {
  String _statusFilter = 'all';

  void _showAttendanceModal(
    BuildContext context,
    ClassSessionModel session,
    List<AttendanceModel> allAttendance,
  ) {
    final records =
        allAttendance.where((a) => a.classId == session.classId).toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text('Attendance — ${session.title}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 400),
          child: SizedBox(
            width: double.maxFinite,
            height: 320,
          child: records.isEmpty
              ? const Center(child: Text('No attendance records yet.'))
              : ListView.separated(
                  itemCount: records.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, i) {
                    final a = records[i];
                    return ListTile(
                      dense: true,
                      title: Text(
                        a.studentName.isNotEmpty ? a.studentName : a.studentId,
                      ),
                      subtitle: Text(
                        'Joined: ${a.joinedAt.toLocal().toString().substring(0, 16)} • Duration: ${a.duration ~/ 60}m ${a.duration % 60}s',
                      ),
                    );
                  },
                ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPlatformReport({
    required List<AppUserModel> users,
    required List<SubjectModel> subjects,
    required List<ClassSessionModel> classes,
    required List<AttendanceModel> attendance,
  }) async {
    final students = users.where((u) => u.role == UserRole.student).length;
    final teachers = users.where((u) => u.role == UserRole.teacher).length;
    final live = classes.where((c) => c.isLive).length;
    final scheduled = classes.where((c) => c.isScheduled).length;
    final completed = classes.where((c) => c.isCompleted).length;

    final report = StringBuffer()
      ..writeln('ANHIRE PLATFORM REPORT (${DateTime.now().toIso8601String()})')
      ..writeln('==================================================')
      ..writeln('Total Students: $students')
      ..writeln('Total Teachers: $teachers')
      ..writeln('Total Subjects: ${subjects.length}')
      ..writeln('Total Classes: ${classes.length} (Live: $live, Scheduled: $scheduled, Completed: $completed)')
      ..writeln('Total Attendance Check-ins: ${attendance.length}')
      ..writeln('')
      ..writeln('TEACHER ACTIVITY:');

    for (final t in users.where((u) => u.role == UserRole.teacher)) {
      final tClasses = classes.where((c) => c.teacherId == t.uid).length;
      report.writeln('- ${t.name} (${t.email}): ${t.status.label}, $tClasses classes');
    }

    await Clipboard.setData(ClipboardData(text: report.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Platform report copied to clipboard!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminAllUsersProvider).value ?? [];
    final subjects = ref.watch(adminSubjectsProvider).value ?? [];
    final classesAsync = ref.watch(adminClassesProvider);
    final attendance = ref.watch(adminAttendanceProvider).value ?? [];

    final classes = classesAsync.value ?? [];
    final teachers = users.where((u) => u.role == UserRole.teacher).toList();

    final filtered = _statusFilter == 'all'
        ? classes
        : classes.where((c) => c.status == _statusFilter).toList();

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
                          'Classes, Teacher Activity & Reports',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Monitor scheduled, live & completed classes, cancel sessions, and generate platform reports',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _exportPlatformReport(
                        users: users,
                        subjects: subjects,
                        classes: classes,
                        attendance: attendance,
                      ),
                      icon: const Icon(Icons.summarize_outlined, size: 18),
                      label: const Text('Generate Platform Report'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                ResponsiveGrid(
                  minItemWidth: 210,
                  spacing: 12,
                  children: [
                    AppMetricCard(
                      title: 'Live Classes',
                      value: '${classes.where((c) => c.isLive).length}',
                      subtitle: 'Active right now',
                      icon: Icons.sensors_rounded,
                      iconColor: AppColors.error,
                    ),
                    AppMetricCard(
                      title: 'Scheduled Classes',
                      value: '${classes.where((c) => c.isScheduled).length}',
                      subtitle: 'Upcoming sessions',
                      icon: Icons.schedule_rounded,
                      iconColor: AppColors.warning,
                    ),
                    AppMetricCard(
                      title: 'Completed Classes',
                      value: '${classes.where((c) => c.isCompleted).length}',
                      subtitle: 'Historical sessions',
                      icon: Icons.check_circle_outline,
                      iconColor: AppColors.success,
                    ),
                    AppMetricCard(
                      title: 'Attendance Records',
                      value: '${attendance.length}',
                      subtitle: 'Total student check-ins',
                      icon: Icons.fact_check_outlined,
                      iconColor: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    'all',
                    'live',
                    'scheduled',
                    'completed',
                    'cancelled',
                  ].map((s) {
                    return ChoiceChip(
                      label: Text(s.toUpperCase()),
                      selected: _statusFilter == s,
                      onSelected: (_) => setState(() => _statusFilter = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                if (filtered.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.video_call_outlined,
                    title: 'No Classes Matching Filter',
                    subtitle: 'Scheduled, live, and completed classes appear here.',
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: context.appBorder),
                      itemBuilder: (ctx, i) {
                        final c = filtered[i];
                        final titleWidget = Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              c.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            StatusBadge.fromStatus(c.status),
                          ],
                        );
                        final subtitleText =
                            '${c.subjectName} • Teacher: ${c.teacherName} • ${c.scheduledAt.toLocal().toString().substring(0, 16)}';
                        final actions = Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton(
                              onPressed: () =>
                                  _showAttendanceModal(context, c, attendance),
                              child: const Text('Attendance'),
                            ),
                            if (c.isScheduled || c.isLive)
                              TextButton(
                                onPressed: () async {
                                  final ok = await showConfirmDialog(
                                    context,
                                    title: 'Cancel Class',
                                    message:
                                        'Cancel "${c.title}"? This will close the session immediately.',
                                    confirmLabel: 'Cancel Class',
                                    confirmColor: AppColors.error,
                                  );
                                  if (ok) {
                                    await ref
                                        .read(portalRepositoryProvider)
                                        .cancelClass(c.classId);
                                  }
                                },
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ),
                          ],
                        );
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 600) {
                              return Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    titleWidget,
                                    const SizedBox(height: 4),
                                    Text(
                                      subtitleText,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: context.appTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    actions,
                                  ],
                                ),
                              );
                            }
                            return ListTile(
                              title: titleWidget,
                              subtitle: Text(subtitleText),
                              trailing: actions,
                            );
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 24),

                // Teacher Activity Summary
                Text(
                  'Teacher Activity Summary',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (teachers.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.cast_for_education_outlined,
                    title: 'No Teachers Registered Yet',
                    subtitle: 'Teacher activity metrics will appear here.',
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: teachers.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: context.appBorder),
                      itemBuilder: (ctx, i) {
                        final t = teachers[i];
                        final tClasses =
                            classes.where((c) => c.teacherId == t.uid).length;
                        final tSubjects = subjects
                            .where((s) => s.teacherIds.contains(t.uid))
                            .length;
                        return ListTile(
                          title: Text(
                            t.name.isNotEmpty ? t.name : t.email,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${t.email} • $tSubjects subjects • $tClasses classes created',
                          ),
                          trailing: StatusBadge.fromStatus(t.status.value),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
