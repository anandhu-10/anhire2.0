import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/admin_config.dart';
import '../core/constants/app_colors.dart';
import '../core/models/app_user_model.dart';
import '../core/routing/role_route_guard.dart';
import '../core/widgets/portal_scaffold.dart';
import '../features/admin/providers/admin_portal_provider.dart';
import '../features/admin/screens/admin_classes_reports_screen.dart';
import '../features/admin/screens/admin_dashboard_screen.dart';
import '../features/admin/screens/admin_question_bank_screen.dart';
import '../features/admin/screens/admin_subjects_screen.dart';
import '../features/admin/screens/admin_teacher_approvals_screen.dart';
import '../features/admin/screens/admin_user_management_screen.dart';
import '../features/authentication/screens/access_denied_screen.dart';
import '../features/authentication/screens/account_rejected_screen.dart';
import '../features/authentication/screens/pending_approval_screen.dart';
import '../features/live_classroom/screens/live_classroom_screen.dart';
import '../features/student/screens/student_classes_screen.dart';
import '../features/student/screens/student_progress_screen.dart';
import '../features/teacher/screens/teacher_attendance_screen.dart';
import '../features/teacher/screens/teacher_classes_screen.dart';
import '../features/teacher/screens/teacher_dashboard_screen.dart';
import '../features/teacher/screens/teacher_question_bank_screen.dart';
import '../features/teacher/screens/teacher_subjects_students_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../screens/admin/admin_question_importer.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/intro/profile_setup_screen.dart';
import '../screens/student/aptitude_screen.dart';
import '../screens/student/coding_playground_screen.dart';
import '../screens/student/coding_problems_screen.dart';
import '../screens/student/dashboard_screen.dart';
import '../screens/student/interview_results_screen.dart';
import '../screens/student/interview_runner_screen.dart';
import '../screens/student/leaderboard_screen.dart';
import '../screens/student/mock_interview_screen.dart';
import '../screens/student/practice_hub_screen.dart';
import '../screens/student/profile_screen.dart';
import '../screens/student/resume_report_screen.dart';
import '../screens/student/roadmap_screen.dart';
import '../screens/student/settings_screen.dart';
import '../widgets/responsive_scaffold.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (previous, next) => notifyListeners());
    _ref.listen(appUserProvider, (previous, next) => notifyListeners());
    _ref.listen(profileProvider, (previous, next) => notifyListeners());
  }
}

List<PortalNavItem> _teacherNavItems() => const [
  PortalNavItem(
    label: 'Dashboard',
    route: '/teacher/dashboard',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard,
  ),
  PortalNavItem(
    label: 'Subjects & Students',
    route: '/teacher/subjects',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups,
  ),
  PortalNavItem(
    label: 'Live Classes',
    route: '/teacher/classes',
    icon: Icons.video_call_outlined,
    activeIcon: Icons.video_call,
  ),
  PortalNavItem(
    label: 'Question Bank',
    route: '/teacher/question-bank',
    icon: Icons.quiz_outlined,
    activeIcon: Icons.quiz,
  ),
  PortalNavItem(
    label: 'Attendance Reports',
    route: '/teacher/attendance',
    icon: Icons.fact_check_outlined,
    activeIcon: Icons.fact_check,
  ),
];

List<PortalNavItem> _adminNavItems(int pendingTeachers) => [
  const PortalNavItem(
    label: 'Dashboard',
    route: '/admin/dashboard',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard,
  ),
  PortalNavItem(
    label: 'Teacher Approvals',
    route: '/admin/teacher-approvals',
    icon: Icons.how_to_reg_outlined,
    activeIcon: Icons.how_to_reg,
    badgeCount: pendingTeachers,
  ),
  const PortalNavItem(
    label: 'User Management',
    route: '/admin/users',
    icon: Icons.manage_accounts_outlined,
    activeIcon: Icons.manage_accounts,
  ),
  const PortalNavItem(
    label: 'Subjects & Students',
    route: '/admin/subjects',
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book,
  ),
  const PortalNavItem(
    label: 'Question Bank & Tests',
    route: '/admin/question-bank',
    icon: Icons.quiz_outlined,
    activeIcon: Icons.quiz,
  ),
  const PortalNavItem(
    label: 'Aptitude Importer',
    route: '/admin/importer',
    icon: Icons.upload_file_outlined,
    activeIcon: Icons.upload_file,
  ),
  const PortalNavItem(
    label: 'Classes & Reports',
    route: '/admin/classes',
    icon: Icons.analytics_outlined,
    activeIcon: Icons.analytics,
  ),
];

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authStateProvider);
      final appUserState = ref.read(appUserProvider);
      final profileState = ref.read(profileProvider);

      final isAuthLoading = authState.isLoading;
      final user = authState.value;

      // Only wait for appUser / profile loading once a Firebase Auth user exists.
      final isAppUserLoading = user != null && appUserState.isLoading;
      final appUser = appUserState.value;
      final isStudent = appUser?.isStudentActive ?? false;
      final isProfileLoading = isStudent && profileState.isLoading;

      final profile = profileState.value;
      final isStudentProfileComplete = profile != null && profile.isComplete;

      return RoleRouteGuard.resolveRedirect(
        path: state.uri.path,
        isLoading: isAuthLoading || isAppUserLoading || isProfileLoading,
        isSignedIn: user != null,
        appUser: appUser,
        isStudentProfileComplete: isStudentProfileComplete,
      );
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/teacher/login',
        builder: (context, state) =>
            const LoginScreen(initialPortal: UserRole.teacher),
      ),
      GoRoute(
        path: '/admin/login',
        builder: (context, state) =>
            const LoginScreen(initialPortal: UserRole.admin),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/teacher/register',
        builder: (context, state) =>
            const SignupScreen(initialRole: UserRole.teacher),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) {
          final initialEmail = state.uri.queryParameters['email'];
          return ForgotPasswordScreen(initialEmail: initialEmail);
        },
      ),
      GoRoute(
        path: '/pending-approval',
        builder: (context, state) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: '/teacher/pending-approval',
        builder: (context, state) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: '/account-rejected',
        builder: (context, state) => const AccountRejectedScreen(),
      ),
      GoRoute(
        path: '/account-setup',
        builder: (context, state) =>
            const AccessDeniedScreen(isMissingRoleSetup: true),
      ),
      GoRoute(
        path: '/access-denied',
        builder: (context, state) =>
            const AccessDeniedScreen(isMissingRoleSetup: false),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/classroom/:classId',
        builder: (context, state) => LiveClassroomScreen(
          classId: state.pathParameters['classId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) {
          return Consumer(
            builder: (ctx, ref, _) {
              final appUser = ref.watch(appUserProvider).value;
              if (appUser?.isAdminActive == true &&
                  AdminConfig.isAdminUid(appUser?.uid)) {
                final reqs =
                    ref.watch(adminTeacherRequestsProvider).value ?? [];
                final pendingCount = reqs
                    .where((r) => r.status == AccountStatus.pending)
                    .length;
                return PortalScaffold(
                  portalTitle: 'Admin Portal',
                  portalAccent: AppColors.interviews,
                  navItems: _adminNavItems(pendingCount),
                  child: const SettingsScreen(),
                );
              }
              if (appUser?.isTeacherApproved == true) {
                return PortalScaffold(
                  portalTitle: 'Teacher Portal',
                  portalAccent: AppColors.primary,
                  navItems: _teacherNavItems(),
                  child: const SettingsScreen(),
                );
              }
              return const ResponsiveScaffold(child: SettingsScreen());
            },
          );
        },
      ),

      // =======================================================================
      // STUDENT PORTAL SHELL (Preserves all existing Student routes & features)
      // =======================================================================
      ShellRoute(
        builder: (context, state, child) {
          return ResponsiveScaffold(child: child);
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/student/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/classes',
            builder: (context, state) => const StudentClassesScreen(),
          ),
          GoRoute(
            path: '/student/progress',
            builder: (context, state) => const StudentProgressScreen(),
          ),
          GoRoute(
            path: '/practice',
            builder: (context, state) => const PracticeHubScreen(),
          ),
          GoRoute(
            path: '/coding-problems',
            builder: (context, state) => const CodingProblemsScreen(),
          ),
          GoRoute(
            path: '/coding-playground/:problemId',
            builder: (context, state) => CodingPlaygroundScreen(
              problemId: state.pathParameters['problemId'] ?? 'cp_001',
            ),
          ),
          GoRoute(
            path: '/aptitude',
            builder: (context, state) => const AptitudeScreen(),
          ),
          GoRoute(
            path: '/mock-interview',
            builder: (context, state) => const MockInterviewScreen(),
          ),
          GoRoute(
            path: '/interviews',
            builder: (context, state) => const MockInterviewScreen(),
          ),
          GoRoute(
            path: '/interview-runner/:sessionId',
            builder: (context, state) => InterviewRunnerScreen(
              sessionId: state.pathParameters['sessionId'] ?? '',
            ),
          ),
          GoRoute(
            path: '/interview-results/:sessionId',
            builder: (context, state) => InterviewResultsScreen(
              sessionId: state.pathParameters['sessionId'] ?? '',
            ),
          ),
          GoRoute(
            path: '/resume-report',
            builder: (context, state) => const ResumeReportScreen(),
          ),
          GoRoute(
            path: '/roadmap',
            builder: (context, state) => const RoadmapScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/leaderboard',
            builder: (context, state) => const LeaderboardScreen(),
          ),
        ],
      ),

      // =======================================================================
      // TEACHER PORTAL SHELL
      // =======================================================================
      ShellRoute(
        builder: (context, state, child) {
          return PortalScaffold(
            portalTitle: 'Teacher Portal',
            portalAccent: AppColors.primary,
            navItems: _teacherNavItems(),
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/teacher/dashboard',
            builder: (context, state) => const TeacherDashboardScreen(),
          ),
          GoRoute(
            path: '/teacher/subjects',
            builder: (context, state) =>
                const TeacherSubjectsStudentsScreen(),
          ),
          GoRoute(
            path: '/teacher/classes',
            builder: (context, state) => const TeacherClassesScreen(),
          ),
          GoRoute(
            path: '/teacher/question-bank',
            builder: (context, state) => const TeacherQuestionBankScreen(),
          ),
          GoRoute(
            path: '/teacher/attendance',
            builder: (context, state) => const TeacherAttendanceScreen(),
          ),
        ],
      ),

      // =======================================================================
      // ADMIN PORTAL SHELL
      // =======================================================================
      ShellRoute(
        builder: (context, state, child) {
          return Consumer(
            builder: (ctx, ref, _) {
              final reqs = ref.watch(adminTeacherRequestsProvider).value ?? [];
              final pendingCount = reqs
                  .where((r) => r.status == AccountStatus.pending)
                  .length;
              return PortalScaffold(
                portalTitle: 'Admin Portal',
                portalAccent: AppColors.interviews,
                navItems: _adminNavItems(pendingCount),
                child: child,
              );
            },
          );
        },
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/teacher-approvals',
            builder: (context, state) => const AdminTeacherApprovalsScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const AdminUserManagementScreen(),
          ),
          GoRoute(
            path: '/admin/subjects',
            builder: (context, state) => const AdminSubjectsScreen(),
          ),
          GoRoute(
            path: '/admin/question-bank',
            builder: (context, state) => const AdminQuestionBankScreen(),
          ),
          GoRoute(
            path: '/admin/importer',
            builder: (context, state) => const AdminQuestionImporterScreen(),
          ),
          GoRoute(
            path: '/admin/classes',
            builder: (context, state) => const AdminClassesReportsScreen(),
          ),
        ],
      ),
    ],
  );
});
