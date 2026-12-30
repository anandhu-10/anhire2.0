import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/admin_portal_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appUser = ref.watch(appUserProvider).value;
    final users = ref.watch(adminAllUsersProvider).value ?? [];
    final teacherReqs = ref.watch(adminTeacherRequestsProvider).value ?? [];
    final subjects = ref.watch(adminSubjectsProvider).value ?? [];
    final papers = ref.watch(adminQuestionPapersProvider).value ?? [];
    final aptitudeProblems =
        ref.watch(adminAptitudeProblemsProvider).value ?? [];
    final classes = ref.watch(adminClassesProvider).value ?? [];

    final totalStudents =
        users.where((u) => u.role == UserRole.student).length;
    final totalTeachers =
        users.where((u) => u.role == UserRole.teacher).length;
    final pendingApprovals = teacherReqs
        .where((r) => r.status == AccountStatus.pending)
        .length;
    final scheduledClasses = classes.where((c) => c.isScheduled).length;
    final liveClasses = classes.where((c) => c.isLive).length;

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
                Text(
                  'Admin Control Center',
                  style: GoogleFonts.inter(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Signed in as ${appUser?.name ?? "Administrator"} (${appUser?.email ?? ""})',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 18),

                if (pendingApprovals > 0) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.45),
                      ),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 520;
                        final reviewBtn = ElevatedButton(
                          onPressed: () =>
                              context.go('/admin/teacher-approvals'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Review Requests'),
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.pending_actions_rounded,
                                  color: AppColors.warning,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '$pendingApprovals teacher registration request(s) awaiting your approval.',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                      color: context.appTextPrimary,
                                    ),
                                  ),
                                ),
                                if (!isCompact) ...[
                                  const SizedBox(width: 12),
                                  reviewBtn,
                                ],
                              ],
                            ),
                            if (isCompact) ...[
                              const SizedBox(height: 12),
                              reviewBtn,
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // 8 Required Platform KPIs
                ResponsiveGrid(
                  minItemWidth: 220,
                  spacing: 14,
                  children: [
                    AppMetricCard(
                      title: 'Total Students',
                      value: '$totalStudents',
                      subtitle: 'Registered student accounts',
                      icon: Icons.school_outlined,
                      iconColor: AppColors.primary,
                      onTap: () => context.go('/admin/users'),
                    ),
                    AppMetricCard(
                      title: 'Total Teachers',
                      value: '$totalTeachers',
                      subtitle: 'Faculty accounts',
                      icon: Icons.cast_for_education_outlined,
                      iconColor: AppColors.info,
                      onTap: () => context.go('/admin/users'),
                    ),
                    AppMetricCard(
                      title: 'Pending Teacher Approvals',
                      value: '$pendingApprovals',
                      subtitle: 'Requires admin review',
                      icon: Icons.how_to_reg_outlined,
                      iconColor: AppColors.warning,
                      onTap: () => context.go('/admin/teacher-approvals'),
                    ),
                    AppMetricCard(
                      title: 'Total Subjects',
                      value: '${subjects.length}',
                      subtitle: '${subjects.where((s) => s.isActive).length} active',
                      icon: Icons.menu_book_outlined,
                      iconColor: AppColors.resume,
                      onTap: () => context.go('/admin/subjects'),
                    ),
                    AppMetricCard(
                      title: 'Total Question Papers',
                      value: '${papers.length}',
                      subtitle: 'PDF papers & drafts',
                      icon: Icons.description_outlined,
                      iconColor: AppColors.coding,
                      onTap: () => context.go('/admin/question-bank'),
                    ),
                    AppMetricCard(
                      title: 'Total Aptitude Tests',
                      value: '${aptitudeProblems.length}',
                      subtitle: 'Published aptitude questions',
                      icon: Icons.psychology_outlined,
                      iconColor: AppColors.aptitude,
                      onTap: () => context.go('/admin/importer'),
                    ),
                    AppMetricCard(
                      title: 'Scheduled Classes',
                      value: '$scheduledClasses',
                      subtitle: 'Upcoming live sessions',
                      icon: Icons.event_note_outlined,
                      iconColor: AppColors.interviews,
                      onTap: () => context.go('/admin/classes'),
                    ),
                    AppMetricCard(
                      title: 'Currently Live Classes',
                      value: '$liveClasses',
                      subtitle: 'Active classrooms right now',
                      icon: Icons.sensors_rounded,
                      iconColor: AppColors.error,
                      onTap: () => context.go('/admin/classes'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Text(
                  'Quick Navigation',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => context.go('/admin/teacher-approvals'),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('Teacher Approvals'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/users'),
                      icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                      label: const Text('User Management'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/subjects'),
                      icon: const Icon(Icons.class_outlined, size: 18),
                      label: const Text('Subjects & Assignments'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/question-bank'),
                      icon: const Icon(Icons.quiz_outlined, size: 18),
                      label: const Text('Question Bank & Papers'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/importer'),
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Aptitude Test Importer'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/classes'),
                      icon: const Icon(Icons.analytics_outlined, size: 18),
                      label: const Text('Classes & Reports'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
