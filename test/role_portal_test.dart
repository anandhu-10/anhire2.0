import 'package:flutter_test/flutter_test.dart';
import 'package:placementprep/core/models/app_user_model.dart';
import 'package:placementprep/core/models/portal_models.dart';
import 'package:placementprep/core/routing/role_route_guard.dart';

void main() {
  final now = DateTime(2026, 12, 10, 10, 0);

  AppUserModel makeUser({
    required String uid,
    required UserRole role,
    required AccountStatus status,
  }) {
    return AppUserModel(
      uid: uid,
      name: 'Test User',
      email: '$uid@example.com',
      role: role,
      status: status,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('RoleRouteGuard Tests (Scenarios 1-15)', () {
    test('Unauthenticated users are redirected to /login unless on auth routes', () {
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/dashboard',
          isLoading: false,
          isSignedIn: false,
          appUser: null,
          isStudentProfileComplete: false,
        ),
        equals('/login'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/signup',
          isLoading: false,
          isSignedIn: false,
          appUser: null,
          isStudentProfileComplete: false,
        ),
        isNull,
      );
    });

    test('Active Student routes to Student Dashboard and cannot access Teacher or Admin URLs', () {
      final student = makeUser(
        uid: 'stu_1',
        role: UserRole.student,
        status: AccountStatus.active,
      );

      // Redirect from login -> /dashboard
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/login',
          isLoading: false,
          isSignedIn: true,
          appUser: student,
          isStudentProfileComplete: true,
        ),
        equals('/dashboard'),
      );

      // Allowed student routes (including existing aptitude & coding)
      for (final allowed in [
        '/dashboard',
        '/classes',
        '/student/progress',
        '/aptitude',
        '/coding-problems',
        '/coding-playground/cp_001',
        '/mock-interview',
        '/classroom/cls_1',
      ]) {
        expect(
          RoleRouteGuard.resolveRedirect(
            path: allowed,
            isLoading: false,
            isSignedIn: true,
            appUser: student,
            isStudentProfileComplete: true,
          ),
          isNull,
          reason: '$allowed should be accessible to active student',
        );
      }

      // Blocked Teacher & Admin routes
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: student,
          isStudentProfileComplete: true,
        ),
        equals('/access-denied'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/admin/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: student,
          isStudentProfileComplete: true,
        ),
        equals('/access-denied'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/admin/importer',
          isLoading: false,
          isSignedIn: true,
          appUser: student,
          isStudentProfileComplete: true,
        ),
        equals('/access-denied'),
      );
    });

    test('Pending Teacher is forced to /pending-approval and cannot access Teacher Dashboard', () {
      final pendingTeacher = makeUser(
        uid: 'tch_pending',
        role: UserRole.teacher,
        status: AccountStatus.pending,
      );

      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: pendingTeacher,
          isStudentProfileComplete: false,
        ),
        equals('/pending-approval'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/pending-approval',
          isLoading: false,
          isSignedIn: true,
          appUser: pendingTeacher,
          isStudentProfileComplete: false,
        ),
        isNull,
      );
    });

    test('Approved Teacher accesses Teacher Dashboard and is blocked from Admin & Student URLs', () {
      final approvedTeacher = makeUser(
        uid: 'tch_ok',
        role: UserRole.teacher,
        status: AccountStatus.approved,
      );

      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/login',
          isLoading: false,
          isSignedIn: true,
          appUser: approvedTeacher,
          isStudentProfileComplete: false,
        ),
        equals('/teacher/dashboard'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/classes',
          isLoading: false,
          isSignedIn: true,
          appUser: approvedTeacher,
          isStudentProfileComplete: false,
        ),
        isNull,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/admin/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: approvedTeacher,
          isStudentProfileComplete: false,
        ),
        equals('/access-denied'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: approvedTeacher,
          isStudentProfileComplete: false,
        ),
        equals('/access-denied'),
      );
    });

    test('Rejected or Suspended Teacher routes to /account-rejected', () {
      final rejected = makeUser(
        uid: 'tch_rej',
        role: UserRole.teacher,
        status: AccountStatus.rejected,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: rejected,
          isStudentProfileComplete: false,
        ),
        equals('/account-rejected'),
      );

      final suspended = makeUser(
        uid: 'tch_susp',
        role: UserRole.teacher,
        status: AccountStatus.suspended,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: suspended,
          isStudentProfileComplete: false,
        ),
        equals('/account-rejected'),
      );
    });

    test('Active Admin accesses Admin Dashboard and cannot open Teacher Dashboard', () {
      final admin = makeUser(
        uid: 'adm_1',
        role: UserRole.admin,
        status: AccountStatus.active,
      );

      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/login',
          isLoading: false,
          isSignedIn: true,
          appUser: admin,
          isStudentProfileComplete: false,
        ),
        equals('/admin/dashboard'),
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/admin/teacher-approvals',
          isLoading: false,
          isSignedIn: true,
          appUser: admin,
          isStudentProfileComplete: false,
        ),
        isNull,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/teacher/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: admin,
          isStudentProfileComplete: false,
        ),
        equals('/access-denied'),
      );
    });

    test('Missing or invalid role routes to /account-setup', () {
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: null,
          isStudentProfileComplete: false,
        ),
        equals('/account-setup'),
      );

      final invalid = makeUser(
        uid: 'inv_1',
        role: UserRole.unknown,
        status: AccountStatus.unknown,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          path: '/dashboard',
          isLoading: false,
          isSignedIn: true,
          appUser: invalid,
          isStudentProfileComplete: false,
        ),
        equals('/account-setup'),
      );
    });
  });

  group('Portal Models & Legacy Compatibility Tests', () {
    test('Legacy student document without status field defaults to active', () {
      final user = AppUserModel.fromMap({
        'uid': 'legacy_stu',
        'name': 'Legacy Student',
        'email': 'legacy@example.com',
        'role': 'student',
      });
      expect(user.role, equals(UserRole.student));
      expect(user.status, equals(AccountStatus.active));
      expect(user.isStudentActive, isTrue);
    });

    test('ClassSessionModel capacity & status helpers work accurately', () {
      final session = ClassSessionModel(
        classId: 'c1',
        subjectId: 's1',
        teacherId: 't1',
        title: 'DSA Live',
        description: 'Trees & Graphs',
        scheduledAt: now,
        duration: 60,
        status: 'live',
        meetingId: 'anhire-class-c1',
        maxParticipants: 30,
        activeParticipantsCount: 30,
      );
      expect(session.isLive, isTrue);
      expect(session.isFull, isTrue);
    });

    test('AttendanceModel duration computation is non-negative', () {
      final joined = DateTime(2026, 12, 10, 10, 0, 0);
      final left = DateTime(2026, 12, 10, 10, 45, 30);
      expect(AttendanceModel.computeDurationSeconds(joined, left), equals(2730));
      expect(AttendanceModel.computeDurationSeconds(left, joined), equals(0));
    });
  });
}
