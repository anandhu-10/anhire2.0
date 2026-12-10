import '../config/admin_config.dart';
import '../models/app_user_model.dart';

class RoleRouteGuard {
  static const List<String> _publicAuthPaths = [
    '/login',
    '/signup',
    '/register',
    '/forgot-password',
    '/teacher/login',
    '/teacher/register',
    '/admin/login',
  ];

  static const List<String> _studentAllowedPrefixes = [
    '/dashboard',
    '/student/dashboard',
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
    '/teacher/dashboard',
    '/teacher/subjects',
    '/teacher/classes',
    '/teacher/question-bank',
    '/teacher/attendance',
    '/classroom',
    '/settings',
    '/access-denied',
  ];

  static const List<String> _adminAllowedPrefixes = [
    '/admin/dashboard',
    '/admin/teacher-approvals',
    '/admin/users',
    '/admin/subjects',
    '/admin/question-bank',
    '/admin/importer',
    '/admin/classes',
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

  static bool _isVerifiedAdmin(
    AppUserModel? user, {
    String? overrideAdminUid,
  }) {
    if (user == null) return false;
    return user.isAdminActive &&
        AdminConfig.isAdminUid(user.uid, overrideAdminUid: overrideAdminUid);
  }

  static String homeRouteFor(
    AppUserModel? user, {
    String? overrideAdminUid,
  }) {
    if (user == null || user.role == UserRole.unknown) {
      return '/account-setup';
    }
    if (_isVerifiedAdmin(user, overrideAdminUid: overrideAdminUid)) {
      return '/admin/dashboard';
    }
    if (user.role == UserRole.admin) {
      return '/account-setup';
    }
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
    String? overrideAdminUid,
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

    // Admin access allowed ONLY when authenticated UID matches fixed Admin UID
    if (appUser.role == UserRole.admin) {
      if (!_isVerifiedAdmin(appUser, overrideAdminUid: overrideAdminUid)) {
        if (path == '/access-denied' || path == '/account-setup') return null;
        return '/access-denied';
      }
      if (isAuthRoute ||
          path == '/splash' ||
          path == '/' ||
          path == '/pending-approval' ||
          path == '/teacher/pending-approval' ||
          path == '/account-rejected' ||
          path == '/account-setup') {
        return '/admin/dashboard';
      }
      if (!_matchesPrefix(path, _adminAllowedPrefixes)) {
        return '/access-denied';
      }
      return null;
    }

    // Teacher awaiting admin approval
    if (appUser.isTeacherPending) {
      if (path == '/pending-approval' || path == '/teacher/pending-approval') {
        return null;
      }
      return '/pending-approval';
    }

    // Rejected, suspended, or deactivated accounts
    if (appUser.isTeacherBlocked || appUser.isDeactivatedOrBlocked) {
      return path == '/account-rejected' ? null : '/account-rejected';
    }

    // Approved Teacher portal routing
    if (appUser.isTeacherApproved) {
      if (isAuthRoute ||
          path == '/splash' ||
          path == '/' ||
          path == '/pending-approval' ||
          path == '/teacher/pending-approval' ||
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
          path == '/teacher/pending-approval' ||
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
