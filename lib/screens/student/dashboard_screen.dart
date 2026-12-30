import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/portal_models.dart';
import '../../features/student/providers/student_portal_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/resume_provider.dart';
import '../../providers/coding_provider.dart';
import '../../providers/aptitude_provider.dart';
import '../../providers/interview_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../core/constants/gamification.dart';
import '../../widgets/medal_badge_widget.dart';
import '../../widgets/responsive_grid.dart';
import '../../widgets/app_components.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final appUser = ref.watch(appUserProvider).value;
    final profileState = ref.watch(profileProvider);
    final enrolledSubjects = ref.watch(enrolledSubjectsProvider).value ?? [];
    final studentClasses = ref.watch(studentClassesProvider).value ?? [];
    final studentAttendance = ref.watch(studentAttendanceProvider).value ?? [];
    final latestReport = ref.watch(latestResumeReportProvider).value;
    final submissionsState = ref.watch(userSubmissionsProvider);
    final codingProblemsState = ref.watch(codingProblemsProvider);
    final aptitudeResultsState = ref.watch(userAptitudeResultsProvider);
    final roadmapState = ref.watch(userRoadmapProvider).value;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final isCompact = width < AppBreakpoints.compactBreakpoint;
    final isDesktop = width >= 860.0;

    final resumeScore = latestReport?.overallScore ?? 0;

    // Calculate Coding Problems Solved
    final submissions = submissionsState.value ?? [];
    final totalProblems = codingProblemsState.value?.length ?? 30;
    final solvedProblemIds = submissions
        .where((s) => s.passed)
        .map((s) => s.problemId)
        .toSet();
    final solvedCount = solvedProblemIds.length;
    final codingPercent =
        ((solvedCount / (totalProblems > 0 ? totalProblems : 1)) * 100).round();

    // Calculate Aptitude Accuracy
    final aptitudeResults = aptitudeResultsState.value ?? [];
    final latestAptitude = aptitudeResults.isNotEmpty
        ? aptitudeResults.first
        : null;
    final aptitudeAccuracy = latestAptitude != null
        ? latestAptitude.accuracy.round()
        : 0;

    // Calculate Interview Stats
    final userId = user?.uid ?? '';
    final interviewAvgState = ref.watch(interviewAverageProvider(userId));
    final interviewHistoryState = ref.watch(interviewHistoryProvider(userId));
    final interviewAvg = interviewAvgState.value ?? 0;
    final interviewCount = interviewHistoryState.value?.length ?? 0;

    // Practice activity today
    final now = DateTime.now();
    final todaySubmissions = submissions
        .where(
          (s) =>
              s.submittedAt.year == now.year &&
              s.submittedAt.month == now.month &&
              s.submittedAt.day == now.day,
        )
        .toList();
    final todayAptitude = aptitudeResults
        .where(
          (a) =>
              a.completedAt.year == now.year &&
              a.completedAt.month == now.month &&
              a.completedAt.day == now.day,
        )
        .toList();
    final hasPracticedToday =
        todaySubmissions.isNotEmpty || todayAptitude.isNotEmpty;

    final targetRole = roadmapState?.role.isNotEmpty == true
        ? roadmapState!.role
        : (profileState.value?.preferredRole.isNotEmpty == true
              ? profileState.value!.preferredRole
              : 'Software Engineer');

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 16.0 : 22.0,
          vertical: isCompact ? 18.0 : 26.0,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =============================================================
                // 1. DASHBOARD HERO SECTION + STUDENT WELCOME & PORTAL SUMMARY
                // =============================================================
                _buildHeroSection(
                  context,
                  ref: ref,
                  userId: userId,
                  studentName: profileState.value?.fullName.isNotEmpty == true
                      ? profileState.value!.fullName
                      : (appUser?.name ?? user?.displayName ?? 'Student'),
                  profileSubtitle: profileState.value != null
                      ? '${profileState.value!.branch} • ${profileState.value!.targetSemester} • ${profileState.value!.preferredRole}'
                      : (appUser?.email ?? ''),
                  isDark: isDark,
                  isCompact: isCompact,
                  now: now,
                ),
                const SizedBox(height: 20),

                // Student Portal Overview: Live Classes, Enrolled Subjects & Attendance
                _buildStudentPortalOverview(
                  context,
                  enrolledSubjects: enrolledSubjects,
                  studentClasses: studentClasses,
                  attendance: studentAttendance,
                ),
                const SizedBox(height: 20),

                // Streak Banner (if user hasn't practiced today)
                if (!hasPracticedToday) ...[
                  _buildStreakReminderBanner(context, isDark: isDark),
                  const SizedBox(height: 20),
                ],

                // =============================================================
                // 2. DASHBOARD METRIC CARDS (4 PRIMARY CARDS)
                // =============================================================
                ResponsiveGrid(
                  minItemWidth: 220.0,
                  spacing: 14.0,
                  children: [
                    // 1. Resume Score (Green)
                    AppMetricCard(
                      title: 'Resume Score',
                      value: resumeScore > 0
                          ? '$resumeScore/100'
                          : 'Not scanned',
                      subtitle: latestReport != null
                          ? 'Evaluated by AI'
                          : 'Upload PDF in Profile',
                      icon: Icons.description_outlined,
                      iconColor: AppColors.resume,
                      trailingBadge: resumeScore > 0
                          ? SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(
                                value: resumeScore / 100,
                                strokeWidth: 3.2,
                                color: AppColors.resume,
                                backgroundColor: isDark
                                    ? AppColors.bgDarkSurfaceAlt
                                    : AppColors.softGreen,
                              ),
                            )
                          : null,
                      onTap: () => context.go('/resume-report'),
                    ),

                    // 2. Problems Solved (Orange)
                    AppMetricCard(
                      title: 'Problems Solved',
                      value: '$solvedCount/$totalProblems',
                      subtitle: '$codingPercent% of challenges',
                      icon: Icons.terminal_rounded,
                      iconColor: AppColors.coding,
                      trailingBadge: AppBadge(
                        label: '$codingPercent%',
                        variant: AppBadgeVariant.warning,
                      ),
                      onTap: () => context.go('/coding-problems'),
                    ),

                    // 3. Aptitude Accuracy (Blue)
                    AppMetricCard(
                      title: 'Aptitude Accuracy',
                      value: aptitudeResults.isNotEmpty
                          ? '$aptitudeAccuracy%'
                          : 'No tests',
                      subtitle: latestAptitude != null
                          ? '${latestAptitude.correctAnswers}/${latestAptitude.totalQuestions} correct'
                          : 'Take a PYQ quiz',
                      icon: Icons.psychology_outlined,
                      iconColor: AppColors.aptitude,
                      trailingBadge: aptitudeResults.isNotEmpty
                          ? AppBadge(
                              label: 'PYQs',
                              variant: AppBadgeVariant.secondary,
                            )
                          : null,
                      onTap: () => context.go('/aptitude'),
                    ),

                    // 4. Interview Readiness (Purple)
                    AppMetricCard(
                      title: 'Interview Readiness',
                      value: interviewAvg > 0
                          ? '$interviewAvg%'
                          : 'No sessions',
                      subtitle: interviewCount > 0
                          ? '$interviewCount sessions completed'
                          : 'Start mock interview',
                      icon: Icons.video_call_outlined,
                      iconColor: AppColors.interviews,
                      trailingBadge: interviewCount > 0
                          ? AppBadge(
                              label: '$interviewCount done',
                              variant: AppBadgeVariant.primary,
                            )
                          : null,
                      onTap: () => context.go('/mock-interview'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // =============================================================
                // 3. PREPARATION PERFORMANCE CHART & TODAY'S PLAN
                // =============================================================
                if (isDesktop) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Performance Chart (Expanded left)
                      Expanded(
                        flex: 6,
                        child: _buildPerformanceChartCard(
                          context,
                          isDark: isDark,
                          resumeScore: resumeScore,
                          codingPercent: codingPercent,
                          aptitudeAccuracy: aptitudeAccuracy,
                          interviewAvg: interviewAvg,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Today's Preparation Plan (Right column)
                      Expanded(
                        flex: 4,
                        child: _buildTodaysPlanCard(
                          context,
                          isDark: isDark,
                          hasCodingToday: todaySubmissions.isNotEmpty,
                          hasAptitudeToday: todayAptitude.isNotEmpty,
                          hasInterviewToday:
                              interviewHistoryState.value?.any(
                                (i) =>
                                    i.completedAt != null &&
                                    i.completedAt!.year == now.year &&
                                    i.completedAt!.month == now.month &&
                                    i.completedAt!.day == now.day,
                              ) ??
                              false,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  _buildPerformanceChartCard(
                    context,
                    isDark: isDark,
                    resumeScore: resumeScore,
                    codingPercent: codingPercent,
                    aptitudeAccuracy: aptitudeAccuracy,
                    interviewAvg: interviewAvg,
                  ),
                  const SizedBox(height: 16),
                  _buildTodaysPlanCard(
                    context,
                    isDark: isDark,
                    hasCodingToday: todaySubmissions.isNotEmpty,
                    hasAptitudeToday: todayAptitude.isNotEmpty,
                    hasInterviewToday:
                        interviewHistoryState.value?.any(
                          (i) =>
                              i.completedAt != null &&
                              i.completedAt!.year == now.year &&
                              i.completedAt!.month == now.month &&
                              i.completedAt!.day == now.day,
                        ) ??
                        false,
                  ),
                ],
                const SizedBox(height: 24),

                // =============================================================
                // 4. PERSONALIZED LEARNING ROADMAP HORIZONTAL PROGRESSION
                // =============================================================
                _buildHorizontalRoadmapCard(
                  context,
                  isDark: isDark,
                  isCompact: isCompact,
                  targetRole: targetRole,
                  overallProgress:
                      roadmapState?.overallProgress ??
                      ((solvedCount > 0 ? 0.35 : 0.15)),
                  solvedCount: solvedCount,
                  aptitudeCount: aptitudeResults.length,
                  interviewCount: interviewCount,
                ),
                const SizedBox(height: 24),

                // =============================================================
                // 5. QUICK ACTIONS
                // =============================================================
                AppSectionHeader(
                  title: 'Quick Actions',
                  subtitle:
                      'Jump directly into your target placement preparation modules',
                ),
                const SizedBox(height: 14),
                _buildQuickActions(
                  context,
                  isCompact: isCompact,
                  isDark: isDark,
                ),
                const SizedBox(height: 26),

                // =============================================================
                // 6. RECENT ACTIVITY
                // =============================================================
                AppSectionHeader(
                  title: 'Recent Activity',
                  subtitle:
                      'Your latest coding submissions and assessment sessions',
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    children: [
                      if (submissions.isNotEmpty ||
                          aptitudeResults.isNotEmpty ||
                          (interviewHistoryState.value?.isNotEmpty ==
                              true)) ...[
                        if (submissions.isNotEmpty)
                          _buildActivityItem(
                            context,
                            icon: Icons.terminal_rounded,
                            iconColor: AppColors.coding,
                            title:
                                'Coding: ${submissions.first.language.toUpperCase()} Submission',
                            subtitle:
                                '${submissions.first.testCasesPassed}/${submissions.first.testCasesTotal} testcases passed — ${submissions.first.verdict}',
                            statusBadge: AppBadge(
                              label: submissions.first.passed
                                  ? 'PASSED'
                                  : 'RETRY',
                              variant: submissions.first.passed
                                  ? AppBadgeVariant.success
                                  : AppBadgeVariant.warning,
                            ),
                          ),
                        if (aptitudeResults.isNotEmpty) ...[
                          if (submissions.isNotEmpty) const Divider(height: 24),
                          _buildActivityItem(
                            context,
                            icon: Icons.psychology_outlined,
                            iconColor: AppColors.aptitude,
                            title: 'Completed Aptitude Test Session',
                            subtitle:
                                '${aptitudeResults.first.correctAnswers}/${aptitudeResults.first.totalQuestions} correct (${aptitudeResults.first.accuracy.round()}%)',
                            statusBadge: AppBadge(
                              label:
                                  '${aptitudeResults.first.accuracy.round()}% ACCURACY',
                              variant: AppBadgeVariant.secondary,
                            ),
                          ),
                        ],
                        if (interviewHistoryState.value?.isNotEmpty ==
                            true) ...[
                          if (submissions.isNotEmpty ||
                              aptitudeResults.isNotEmpty)
                            const Divider(height: 24),
                          _buildActivityItem(
                            context,
                            icon: Icons.video_call_outlined,
                            iconColor: AppColors.interviews,
                            title: 'Completed AI Mock Interview Session',
                            subtitle:
                                'Overall Readiness Score: ${interviewHistoryState.value!.first.overallScore}/100',
                            statusBadge: AppBadge(
                              label:
                                  '${interviewHistoryState.value!.first.overallScore}/100',
                              variant: AppBadgeVariant.primary,
                            ),
                          ),
                        ],
                      ] else ...[
                        AppEmptyState(
                          icon: Icons.history_rounded,
                          title: 'No recent practice activity yet',
                          message:
                              'Complete a coding problem or aptitude test to track your performance history here!',
                          actionLabel: 'Solve First Problem',
                          onAction: () => context.go('/coding-problems'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. HERO SECTION
  // ===========================================================================
  Widget _buildHeroSection(
    BuildContext context, {
    required WidgetRef ref,
    required String userId,
    required String studentName,
    required String profileSubtitle,
    required bool isDark,
    required bool isCompact,
    required DateTime now,
  }) {
    final heroBg = isDark ? AppColors.bgDarkSurface : AppColors.bgLightCard;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 20.0 : 28.0,
        vertical: isCompact ? 22.0 : 26.0,
      ),
      decoration: BoxDecoration(
        color: heroBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Date Pill & Gamification Badge
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              // Date Pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.bgDarkSurfaceAlt
                      : AppColors.softGreen,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: isDark
                          ? const Color(0xFF10B981)
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_getMonthName(now.month)} ${now.day}, ${now.year}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF10B981)
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              // Gamification Tier & Points
              Consumer(
                builder: (context, ref, _) {
                  final ptsObj = ref.watch(userPointsProvider(userId)).value;
                  final pts = ptsObj?.totalPoints ?? 0;
                  final tier = MedalTier.fromPoints(pts);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MedalBadgeWidget(tier: tier, isChip: true),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.bgDarkSurfaceAlt
                              : const Color(0xFFF4F3ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                          ),
                        ),
                        child: Text(
                          '$pts pts',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF10B981)
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Heading: Student Welcome + Placement Journey
          Text(
            'Welcome back, $studentName',
            style: GoogleFonts.inter(
              fontSize: isCompact ? 24 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: isDark
                  ? AppColors.textDarkPrimary
                  : AppColors.textLightPrimary,
            ),
          ),
          if (profileSubtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              profileSubtitle,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 6),

          // Subtitle
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Text(
              'Track your classes, attendance, aptitude tests, coding practice, and interview preparation.',
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 1.45,
                color: isDark
                    ? AppColors.textDarkSecondary
                    : AppColors.textLightSecondary,
              ),
            ),
          ),
          const SizedBox(height: 22),

          // Primary Actions: Practice, Aptitude, Interviews, Classes & Roadmap
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => context.go('/coding-problems'),
                icon: const Icon(Icons.terminal_rounded, size: 18),
                label: Text(
                  'Coding Practice',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/aptitude'),
                icon: const Icon(Icons.psychology_outlined, size: 18),
                label: const Text('Aptitude Test'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/interviews'),
                icon: const Icon(Icons.video_call_outlined, size: 18),
                label: const Text('Interview Prep'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/classes'),
                icon: const Icon(Icons.cast_for_education_outlined, size: 18),
                label: const Text('My Classes'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark
                      ? const Color(0xFF10B981)
                      : AppColors.primary,
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF10B981).withValues(alpha: 0.5)
                        : AppColors.primary.withValues(alpha: 0.4),
                    width: 1.2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => context.go('/roadmap'),
                icon: const Icon(Icons.alt_route_rounded, size: 18),
                label: Text(
                  'View Roadmap',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // STREAK REMINDER BANNER
  // ===========================================================================
  Widget _buildStreakReminderBanner(
    BuildContext context, {
    required bool isDark,
  }) {
    final isNarrow = MediaQuery.of(context).size.width < 520;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.coding.withValues(alpha: 0.12)
            : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.coding.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.coding.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.coding,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Keep your preparation streak alive! 🔥",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textDarkPrimary
                            : AppColors.textLightPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "You haven't practiced today. Spend 10 minutes solving a problem or PYQ quiz.",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textDarkSecondary
                            : AppColors.textLightSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isNarrow) ...[
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coding,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: () => context.go('/coding-problems'),
                  child: const Text('Practice Now'),
                ),
              ],
            ],
          ),
          if (isNarrow) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coding,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                onPressed: () => context.go('/coding-problems'),
                child: const Text('Practice Now'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. PREPARATION PERFORMANCE CHART
  // ===========================================================================
  Widget _buildPerformanceChartCard(
    BuildContext context, {
    required bool isDark,
    required int resumeScore,
    required int codingPercent,
    required int aptitudeAccuracy,
    required int interviewAvg,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preparation Performance',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: isDark
                            ? AppColors.textDarkPrimary
                            : AppColors.textLightPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Multi-dimensional readiness breakdown across preparation tracks',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textDarkSecondary
                            : AppColors.textLightSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.softGreen,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  'Active Metrics',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF10B981) : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Chart Legends with category colors
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildChartLegend(
                label: 'Resume',
                color: AppColors.resume,
                value: '$resumeScore%',
              ),
              _buildChartLegend(
                label: 'Coding',
                color: AppColors.coding,
                value: '$codingPercent%',
              ),
              _buildChartLegend(
                label: 'Aptitude',
                color: AppColors.aptitude,
                value: '$aptitudeAccuracy%',
              ),
              _buildChartLegend(
                label: 'Interviews',
                color: AppColors.interviews,
                value: '$interviewAvg%',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // fl_chart Line Chart
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 3,
                minY: 0,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (val, meta) {
                        const categories = [
                          'Resume',
                          'Coding',
                          'Aptitude',
                          'Interview',
                        ];
                        int idx = val.toInt();
                        if (idx >= 0 &&
                            idx < categories.length &&
                            val == idx.toDouble()) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              categories[idx],
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textDarkSecondary
                                    : AppColors.textLightSecondary,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 25,
                      reservedSize: 32,
                      getTitlesWidget: (val, meta) {
                        return Text(
                          '${val.toInt()}%',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.textDarkMuted
                                : AppColors.textLightMuted,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      FlSpot(0, resumeScore.toDouble()),
                      FlSpot(1, codingPercent.toDouble()),
                      FlSpot(2, aptitudeAccuracy.toDouble()),
                      FlSpot(3, interviewAvg.toDouble()),
                    ],
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: AppColors.primary,
                    barWidth: 3.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        Color dotColor = AppColors.primary;
                        if (index == 0) dotColor = AppColors.resume;
                        if (index == 1) dotColor = AppColors.coding;
                        if (index == 2) dotColor = AppColors.aptitude;
                        if (index == 3) dotColor = AppColors.interviews;
                        return FlDotCirclePainter(
                          radius: 5,
                          color: Colors.white,
                          strokeWidth: 3,
                          strokeColor: dotColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(
                            alpha: isDark ? 0.30 : 0.16,
                          ),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegend({
    required String label,
    required Color color,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textLightSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 3. TODAY'S PLAN CARD
  // ===========================================================================
  Widget _buildTodaysPlanCard(
    BuildContext context, {
    required bool isDark,
    required bool hasCodingToday,
    required bool hasAptitudeToday,
    required bool hasInterviewToday,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Plan",
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textDarkPrimary
                      : AppColors.textLightPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.bgDarkSurfaceAlt
                      : const Color(0xFFF4F3ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Daily Targets',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textDarkSecondary
                        : AppColors.textLightSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _buildPlanItem(
            context,
            isCompleted: hasCodingToday,
            title: 'Solve Coding Problem',
            subtitle: '1 algorithm challenge',
            categoryColor: AppColors.coding,
            onAction: () => context.go('/coding-problems'),
          ),
          const SizedBox(height: 8),

          _buildPlanItem(
            context,
            isCompleted: hasAptitudeToday,
            title: 'Aptitude PYQ Test',
            subtitle: '10 quantitative questions',
            categoryColor: AppColors.aptitude,
            onAction: () => context.go('/aptitude'),
          ),
          const SizedBox(height: 8),

          _buildPlanItem(
            context,
            isCompleted: hasInterviewToday,
            title: 'AI Mock Interview',
            subtitle: 'Behavioral or tech questions',
            categoryColor: AppColors.interviews,
            onAction: () => context.go('/mock-interview'),
          ),
          const SizedBox(height: 8),

          _buildPlanItem(
            context,
            isCompleted: false,
            title: 'Review Roadmap Lesson',
            subtitle: 'Weekly milestone focus',
            categoryColor: AppColors.roadmap,
            onAction: () => context.go('/roadmap'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanItem(
    BuildContext context, {
    required bool isCompleted,
    required String title,
    required String subtitle,
    required Color categoryColor,
    required VoidCallback onAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.bgDarkSurfaceAlt : const Color(0xFFFAF9F5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCompleted
              ? AppColors.success.withValues(alpha: 0.35)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isCompleted ? AppColors.success : categoryColor,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textDarkPrimary
                        : AppColors.textLightPrimary,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textDarkMuted
                        : AppColors.textLightMuted,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: isDark
                    ? AppColors.textDarkMuted
                    : AppColors.textLightMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. HORIZONTAL ROADMAP PROGRESSION CARD
  // ===========================================================================
  Widget _buildHorizontalRoadmapCard(
    BuildContext context, {
    required bool isDark,
    required bool isCompact,
    required String targetRole,
    required double overallProgress,
    required int solvedCount,
    required int aptitudeCount,
    required int interviewCount,
  }) {
    final progressPercent = (overallProgress * 100).round().clamp(0, 100);

    // Progression Milestones
    final milestones = [
      _RoadmapMilestone(
        label: 'Learn Basics',
        icon: Icons.school_rounded,
        color: AppColors.coding,
        isCompleted: solvedCount >= 3,
        isActive: solvedCount < 3,
      ),
      _RoadmapMilestone(
        label: 'Solve Problems',
        icon: Icons.terminal_rounded,
        color: AppColors.coding,
        isCompleted: solvedCount >= 10,
        isActive: solvedCount >= 3 && solvedCount < 10,
      ),
      _RoadmapMilestone(
        label: 'Mock Interviews',
        icon: Icons.video_call_rounded,
        color: AppColors.interviews,
        isCompleted: interviewCount >= 2,
        isActive: solvedCount >= 10 && interviewCount < 2,
      ),
      _RoadmapMilestone(
        label: 'Revise Concepts',
        icon: Icons.psychology_rounded,
        color: AppColors.aptitude,
        isCompleted: aptitudeCount >= 3 && interviewCount >= 2,
        isActive: interviewCount >= 2 && aptitudeCount < 3,
      ),
      _RoadmapMilestone(
        label: 'Get Placed',
        icon: Icons.workspace_premium_rounded,
        color: AppColors.resume,
        isCompleted: overallProgress >= 0.9,
        isActive: overallProgress >= 0.7 && overallProgress < 0.9,
      ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.roadmap.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.alt_route_rounded,
                          size: 16,
                          color: AppColors.roadmap,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Personalized Learning Roadmap',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.textDarkPrimary
                                : AppColors.textLightPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Target Role: $targetRole • $progressPercent% Completed',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => context.go('/roadmap'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                label: const Text('View Full Roadmap'),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: overallProgress.clamp(0.0, 1.0),
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: isDark
                  ? AppColors.bgDarkSurfaceAlt
                  : const Color(0xFFE2E0D8),
            ),
          ),
          const SizedBox(height: 24),

          // Horizontal Milestones Progression
          if (isCompact) ...[
            // Horizontally scrollable on mobile (bounded connector width)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _buildMilestoneNodes(
                  milestones,
                  isDark: isDark,
                  isCompact: true,
                ),
              ),
            ),
          ] else ...[
            // Responsive horizontal flex on desktop/tablet
            Row(
              children: _buildMilestoneNodes(
                milestones,
                isDark: isDark,
                isCompact: false,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildMilestoneNodes(
    List<_RoadmapMilestone> milestones, {
    required bool isDark,
    bool isCompact = false,
  }) {
    List<Widget> list = [];
    for (int i = 0; i < milestones.length; i++) {
      final m = milestones[i];

      list.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: m.isCompleted
                    ? AppColors.primary
                    : (m.isActive
                          ? m.color.withValues(alpha: 0.2)
                          : (isDark
                                ? AppColors.bgDarkSurfaceAlt
                                : const Color(0xFFF1F0EA))),
                shape: BoxShape.circle,
                border: Border.all(
                  color: m.isCompleted
                      ? AppColors.primary
                      : (m.isActive
                            ? m.color
                            : (isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight)),
                  width: m.isActive ? 2 : 1,
                ),
              ),
              child: Icon(
                m.isCompleted ? Icons.check_rounded : m.icon,
                size: 18,
                color: m.isCompleted
                    ? Colors.white
                    : (m.isActive
                          ? m.color
                          : (isDark
                                ? AppColors.textDarkMuted
                                : AppColors.textLightMuted)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              m.label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: m.isActive || m.isCompleted
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: m.isCompleted
                    ? (isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary)
                    : (m.isActive
                          ? m.color
                          : (isDark
                                ? AppColors.textDarkMuted
                                : AppColors.textLightMuted)),
              ),
            ),
          ],
        ),
      );

      // Connector line
      if (i < milestones.length - 1) {
        final line = Container(
          height: 2,
          margin: const EdgeInsets.only(bottom: 24, left: 4, right: 4),
          color: m.isCompleted
              ? AppColors.primary
              : (isDark ? AppColors.borderDark : const Color(0xFFE2E0D8)),
        );
        list.add(
          isCompact ? SizedBox(width: 28, child: line) : Expanded(child: line),
        );
      }
    }
    return list;
  }

  // ===========================================================================
  // 5. QUICK ACTIONS
  // ===========================================================================
  Widget _buildQuickActions(
    BuildContext context, {
    required bool isCompact,
    required bool isDark,
  }) {
    final actions = [
      _QuickActionItem(
        title: 'Coding Practice',
        subtitle: 'Solve algorithms',
        icon: Icons.terminal_rounded,
        color: AppColors.coding,
        onTap: () => context.go('/coding-problems'),
      ),
      _QuickActionItem(
        title: 'Aptitude Test',
        subtitle: 'Company PYQs',
        icon: Icons.psychology_outlined,
        color: AppColors.aptitude,
        onTap: () => context.go('/aptitude'),
      ),
      _QuickActionItem(
        title: 'Mock Interview',
        subtitle: 'AI voice simulator',
        icon: Icons.video_call_outlined,
        color: AppColors.interviews,
        onTap: () => context.go('/mock-interview'),
      ),
      _QuickActionItem(
        title: 'Learning Roadmap',
        subtitle: 'Curriculum plan',
        icon: Icons.alt_route_rounded,
        color: AppColors.roadmap,
        onTap: () => context.go('/roadmap'),
      ),
      _QuickActionItem(
        title: 'Leaderboard',
        subtitle: 'Peer rankings',
        icon: Icons.emoji_events_outlined,
        color: const Color(0xFFF59E0B),
        onTap: () => context.go('/leaderboard'),
      ),
    ];

    if (isCompact) {
      return Column(
        children: actions.map((act) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              tileColor: isDark ? AppColors.bgDarkSurface : Colors.white,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: act.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(act.icon, color: act.color, size: 20),
              ),
              title: Text(
                act.title,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textDarkPrimary
                      : AppColors.textLightPrimary,
                ),
              ),
              subtitle: Text(
                act.subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: isDark
                      ? AppColors.textDarkSecondary
                      : AppColors.textLightSecondary,
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
              onTap: act.onTap,
            ),
          );
        }).toList(),
      );
    }

    return ResponsiveGrid(
      minItemWidth: 165,
      spacing: 10,
      children: actions.map((act) {
        return InkWell(
          onTap: act.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.bgDarkSurface : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: act.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(act.icon, color: act.color, size: 18),
                ),
                const SizedBox(height: 12),
                Text(
                  act.title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textDarkPrimary
                        : AppColors.textLightPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  act.subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textDarkSecondary
                        : AppColors.textLightSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ===========================================================================
  // 6. ACTIVITY ITEM
  // ===========================================================================
  Widget _buildActivityItem(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? statusBadge,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNarrow = MediaQuery.of(context).size.width < 520;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: isDark ? 0.18 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textDarkPrimary
                      : AppColors.textLightPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.textDarkSecondary
                      : AppColors.textLightSecondary,
                ),
              ),
              if (isNarrow && statusBadge != null) ...[
                const SizedBox(height: 6),
                statusBadge,
              ],
            ],
          ),
        ),
        if (!isNarrow && statusBadge != null) ...[
          const SizedBox(width: 8),
          statusBadge,
        ],
      ],
    );
  }

  Widget _buildStudentPortalOverview(
    BuildContext context, {
    required List<SubjectModel> enrolledSubjects,
    required List<ClassSessionModel> studentClasses,
    required List<AttendanceModel> attendance,
  }) {
    final liveClasses = studentClasses.where((c) => c.isLive).toList();
    final upcomingClasses = studentClasses.where((c) => c.isScheduled).toList();
    final completedClasses =
        studentClasses.where((c) => c.isCompleted).toList();
    final attendancePct = completedClasses.isNotEmpty
        ? ((attendance.length / completedClasses.length) * 100)
            .clamp(0, 100)
            .round()
        : (attendance.isNotEmpty ? 100 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (liveClasses.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                final stack = constraints.maxWidth < 520;
                final joinBtn = ElevatedButton.icon(
                  onPressed: liveClasses.first.isFull
                      ? null
                      : () => context.go('/classroom/${liveClasses.first.classId}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.videocam_rounded, size: 18),
                  label: Text(liveClasses.first.isFull ? 'Full' : 'Join Class'),
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.sensors_rounded, color: AppColors.error),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Live Now: ${liveClasses.first.title}',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: context.appTextPrimary,
                                ),
                              ),
                              Text(
                                '${liveClasses.first.subjectName} • Teacher: ${liveClasses.first.teacherName}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.appTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!stack) ...[const SizedBox(width: 12), joinBtn],
                      ],
                    ),
                    if (stack) ...[
                      const SizedBox(height: 12),
                      SizedBox(width: double.infinity, child: joinBtn),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ],
        ResponsiveGrid(
          minItemWidth: 260,
          spacing: 14,
          children: [
            AppCard(
              onTap: () => context.go('/classes'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${enrolledSubjects.length} Enrolled Subjects',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: context.appTextPrimary,
                          ),
                        ),
                        Text(
                          enrolledSubjects.isEmpty
                              ? 'View subjects & schedules'
                              : enrolledSubjects
                                  .take(2)
                                  .map((s) => s.subjectName)
                                  .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            AppCard(
              onTap: () => context.go('/classes'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: AppColors.info,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${upcomingClasses.length} Upcoming • ${liveClasses.length} Live',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: context.appTextPrimary,
                          ),
                        ),
                        Text(
                          upcomingClasses.isNotEmpty
                              ? 'Next: ${upcomingClasses.first.title}'
                              : 'No upcoming classes scheduled',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            AppCard(
              onTap: () => context.go('/student/progress'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.fact_check_outlined,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Attendance: $attendancePct%',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: context.appTextPrimary,
                          ),
                        ),
                        Text(
                          '${attendance.length} attended • View results',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }
}

class _RoadmapMilestone {
  final String label;
  final IconData icon;
  final Color color;
  final bool isCompleted;
  final bool isActive;

  const _RoadmapMilestone({
    required this.label,
    required this.icon,
    required this.color,
    required this.isCompleted,
    required this.isActive,
  });
}

class _QuickActionItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
