import '../models/app_user_model.dart';

class RoleRouteGuard {
  static const List<String> _publicAuthPaths = [
    '/login',
    '/signup',
    '/forgot-password',
  ];

  static const List<String> _studentAllowedPrefixes = [
    '/dashboard',
    '/classes',
    '/student/progress',
    '/classroom',
    '/practice',
    '/coding-problems',
    '/coding-playground',
    '/aptitude',
    '/mock-interview',
    '/interviews',
    '/interview-runner',
    '/interview-results',
    '/resume-report',
    '/roadmap',
    '/profile',
    '/leaderboard',
    '/settings',
    '/profile-setup',
    '/access-denied',
  ];

  static const List<String> _teacherAllowedPrefixes = [
    '/teacher',
    '/classroom',
    '/settings',
    '/access-denied',
  ];

  static const List<String> _adminAllowedPrefixes = [
    '/admin',
    '/classroom',
    '/settings',
    '/access-denied',
  ];

  static bool _matchesPrefix(String path, List<String> prefixes) {
    for (final p in prefixes) {
      if (path == p || path.startsWith('$p/')) return true;
    }
    return false;
  }

  static String homeRouteFor(AppUserModel? user) {
    if (user == null || user.role == UserRole.unknown) {
      return '/account-setup';
    }
    if (user.isAdminActive) return '/admin/dashboard';
    if (user.isTeacherApproved) return '/teacher/dashboard';
    if (user.isTeacherPending) return '/pending-approval';
    if (user.isTeacherBlocked || user.isDeactivatedOrBlocked) {
      return '/account-rejected';
    }
    if (user.isStudentActive) return '/dashboard';
    return '/account-setup';
  }

  /// Resolves redirect target for GoRouter, or null if the navigation is permitted.
  static String? resolveRedirect({
    required String path,
    required bool isLoading,
    required bool isSignedIn,
    required AppUserModel? appUser,
    required bool isStudentProfileComplete,
  }) {
    if (isLoading) {
      return path == '/splash' ? null : '/splash';
    }

    final isAuthRoute = _publicAuthPaths.contains(path);

    if (!isSignedIn) {
      return isAuthRoute ? null : '/login';
    }

    // Signed in but missing/invalid role document
    if (appUser == null || appUser.role == UserRole.unknown) {
      if (path == '/account-setup' || path == '/access-denied') return null;
      return '/account-setup';
    }

    // Teacher awaiting admin approval
    if (appUser.isTeacherPending) {
      return path == '/pending-approval' ? null : '/pending-approval';
    }

    // Rejected, suspended, or deactivated accounts
    if (appUser.isTeacherBlocked || appUser.isDeactivatedOrBlocked) {
      return path == '/account-rejected' ? null : '/account-rejected';
    }

    // Admin portal routing
    if (appUser.isAdminActive) {
      if (isAuthRoute ||
          path == '/splash' ||
          path == '/' ||
          path == '/pending-approval' ||
          path == '/account-rejected' ||
          path == '/account-setup') {
        return '/admin/dashboard';
      }
      if (!_matchesPrefix(path, _adminAllowedPrefixes)) {
        return '/access-denied';
      }
      return null;
    }

    // Approved Teacher portal routing
    if (appUser.isTeacherApproved) {
      if (isAuthRoute ||
          path == '/splash' ||
          path == '/' ||
          path == '/pending-approval' ||
          path == '/account-rejected' ||
          path == '/account-setup') {
        return '/teacher/dashboard';
      }
      if (!_matchesPrefix(path, _teacherAllowedPrefixes)) {
        return '/access-denied';
      }
      return null;
    }

    // Active Student portal routing
    if (appUser.isStudentActive) {
      if (!isStudentProfileComplete) {
        return path == '/profile-setup' ? null : '/profile-setup';
      }
      if (isAuthRoute ||
          path == '/splash' ||
          path == '/' ||
          path == '/pending-approval' ||
          path == '/account-rejected' ||
          path == '/account-setup') {
        return '/dashboard';
      }
      if (!_matchesPrefix(path, _studentAllowedPrefixes)) {
        return '/access-denied';
      }
      return null;
    }

    return '/account-setup';
  }
}
