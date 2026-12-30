import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/aptitude_provider.dart';
import '../../../providers/coding_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/student_portal_provider.dart';

class StudentProgressScreen extends ConsumerWidget {
  const StudentProgressScreen({super.key});

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final rem = seconds % 60;
    if (mins == 0) return '${rem}s';
    return '${mins}m ${rem}s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final appUser = ref.watch(appUserProvider).value;
    final attendanceAsync = ref.watch(studentAttendanceProvider);
    final classesAsync = ref.watch(studentClassesProvider);
    final aptitudeResultsAsync = ref.watch(userAptitudeResultsProvider);
    final codingSubmissionsAsync = ref.watch(userSubmissionsProvider);
    final codingProblemsAsync = ref.watch(codingProblemsProvider);

    final attendance = attendanceAsync.value ?? [];
    final classes = classesAsync.value ?? [];
    final completedClasses = classes.where((c) => c.isCompleted).toList();
    final aptitudeResults = aptitudeResultsAsync.value ?? [];
    final submissions = codingSubmissionsAsync.value ?? [];
    final totalProblems = codingProblemsAsync.value?.length ?? 0;
    final solvedIds =
        submissions.where((s) => s.passed).map((s) => s.problemId).toSet();

    final attendancePct = completedClasses.isNotEmpty
        ? ((attendance.length / completedClasses.length) * 100)
            .clamp(0, 100)
            .round()
        : (attendance.isNotEmpty ? 100 : 0);

    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 14 : 22,
          vertical: isMobile ? 16 : 24,
        ),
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
                          'Attendance, Profile & Results',
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 21 : 24,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Track class attendance, completed sessions, aptitude scores, and coding progress',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/profile'),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Profile'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Summary Cards
                ResponsiveGrid(
                  minItemWidth: 220,
                  spacing: 14,
                  children: [
                    AppMetricCard(
                      title: 'Attendance Rate',
                      value: '$attendancePct%',
                      subtitle: '${attendance.length} sessions attended',
                      icon: Icons.how_to_reg_rounded,
                      iconColor: AppColors.primary,
                    ),
                    AppMetricCard(
                      title: 'Completed Classes',
                      value: '${completedClasses.length}',
                      subtitle: 'Across enrolled subjects',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.info,
                    ),
                    AppMetricCard(
                      title: 'Aptitude Tests',
                      value: '${aptitudeResults.length}',
                      subtitle: aptitudeResults.isNotEmpty
                          ? 'Latest: ${aptitudeResults.first.accuracy.round()}%'
                          : 'No tests taken yet',
                      icon: Icons.psychology_outlined,
                      iconColor: AppColors.aptitude,
                      onTap: () => context.go('/aptitude'),
                    ),
                    AppMetricCard(
                      title: 'Coding Solved',
                      value: '${solvedIds.length}/$totalProblems',
                      subtitle: '${submissions.length} total submissions',
                      icon: Icons.terminal_rounded,
                      iconColor: AppColors.coding,
                      onTap: () => context.go('/coding-problems'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Profile Summary Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Student Information',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.appTextPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/profile'),
                            child: const Text('Manage Full Profile'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 24,
                        runSpacing: 10,
                        children: [
                          _MetaChip('Name', profile?.fullName ?? appUser?.name ?? '-'),
                          _MetaChip('Email', appUser?.email ?? '-'),
                          _MetaChip('Branch', profile?.branch ?? '-'),
                          _MetaChip('Semester', profile?.targetSemester ?? '-'),
                          _MetaChip('Target Role', profile?.preferredRole ?? '-'),
                          if (profile?.cgpa != null)
                            _MetaChip('CGPA', '${profile!.cgpa}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Attendance History
                Text(
                  'Class Attendance Log',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (attendance.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.fact_check_outlined,
                    title: 'No Attendance Records Yet',
                    subtitle:
                        'When you join live classes, your join/leave timestamps and duration are recorded automatically.',
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: attendance.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: context.appBorder),
                      itemBuilder: (ctx, i) {
                        final rec = attendance[i];
                        final matchingClass = classes
                            .where((c) => c.classId == rec.classId)
                            .toList();
                        final title = matchingClass.isNotEmpty
                            ? matchingClass.first.title
                            : 'Class ${rec.classId}';
                        return ListTile(
                          leading: const Icon(
                            Icons.videocam_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Joined: ${rec.joinedAt.toLocal().toString().substring(0, 16)} • Duration: ${_formatDuration(rec.duration)}',
                          ),
                          trailing: StatusBadge(
                            label: rec.leftAt != null ? 'RECORDED' : 'IN SESSION',
                            color: rec.leftAt != null
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 24),

                // Recent Aptitude Results
                Text(
                  'Aptitude Test Results',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (aptitudeResults.isEmpty)
                  EmptyStateCard(
                    icon: Icons.quiz_outlined,
                    title: 'No Aptitude Attempts Yet',
                    subtitle:
                        'Take a timed aptitude practice test to see your accuracy and topic breakdown.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/aptitude'),
                      child: const Text('Start Aptitude Test'),
                    ),
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: aptitudeResults.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: context.appBorder),
                      itemBuilder: (ctx, i) {
                        final res = aptitudeResults[i];
                        return ListTile(
                          leading: const Icon(
                            Icons.analytics_outlined,
                            color: AppColors.aptitude,
                          ),
                          title: Text(
                            'Score: ${res.correctAnswers}/${res.totalQuestions} (${res.accuracy.toStringAsFixed(1)}%)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Completed: ${res.completedAt.toLocal().toString().substring(0, 16)}',
                          ),
                          trailing: StatusBadge(
                            label: res.accuracy >= 70 ? 'STRONG' : 'PRACTICE',
                            color: res.accuracy >= 70
                                ? AppColors.success
                                : AppColors.warning,
                          ),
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

class _MetaChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetaChip(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.appSurfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: context.appTextMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.appTextPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
