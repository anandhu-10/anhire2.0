import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../core/config/admin_config.dart';
import '../core/models/app_user_model.dart';
import '../core/repositories/portal_repository.dart';
import '../repositories/auth_repository.dart';
import '../utils/firebase_error_handler.dart';
import 'user_provider.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges;
});

final currentUserUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.uid;
});

final currentUserRoleProvider = Provider<UserRole>((ref) {
  return ref.watch(appUserProvider).value?.role ?? UserRole.unknown;
});

final currentAccountStatusProvider = Provider<AccountStatus>((ref) {
  return ref.watch(appUserProvider).value?.status ?? AccountStatus.unknown;
});

final teacherApprovalStatusProvider = Provider<AccountStatus?>((ref) {
  final appUser = ref.watch(appUserProvider).value;
  if (appUser == null || appUser.role != UserRole.teacher) return null;
  return appUser.status;
});

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(() {
  return AuthController();
});

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn(
    String email,
    String password, {
    UserRole? expectedRole,
  }) async {
    state = const AsyncValue.loading();
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(email, password);
      final user = credential.user;

      if (user != null && expectedRole != null) {
        if (AdminConfig.isAdminUid(user.uid) &&
            expectedRole != UserRole.admin) {
          await ref.read(authRepositoryProvider).signOut();
          throw AuthPortalException(
            'Administrator accounts must sign in through the Admin Login tab.',
          );
        }

        final portalRepo = ref.read(portalRepositoryProvider);
        final appUser = await portalRepo.ensureLegacyStudentUser(
          uid: user.uid,
          email: user.email ?? email,
          displayName: user.displayName,
        );

        if (appUser == null || appUser.role != expectedRole) {
          await ref.read(authRepositoryProvider).signOut();
          final roleName = expectedRole == UserRole.teacher
              ? 'Teacher'
              : (expectedRole == UserRole.student ? 'Student' : 'Admin');
          throw AuthPortalException(
            'This account is not registered as a $roleName. Please select the matching portal login.',
          );
        }
      }

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Password-only Admin authentication on Firebase Spark plan:
  /// uses the preconfigured non-secret Admin email + user-entered password via
  /// Firebase Email/Password Auth, then strictly verifies UID == AdminConfig.adminUid.
  Future<void> signInAsAdmin(String password) async {
    state = const AsyncValue.loading();
    try {
      if (!AdminConfig.isConfigured) {
        throw AuthPortalException(
          'Admin account is not configured. Set ADMIN_EMAIL and ADMIN_UID in AdminConfig.',
        );
      }

      final credential = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(AdminConfig.adminEmail, password);
      final user = credential.user;

      if (user == null || !AdminConfig.isAdminUid(user.uid)) {
        await ref.read(authRepositoryProvider).signOut();
        throw AuthPortalException(
          'Access denied: authenticated UID does not match the configured Admin UID.',
        );
      }

      await ref.read(portalRepositoryProvider).ensureAdminUserRecord(
            uid: user.uid,
            email: user.email ?? AdminConfig.adminEmail,
          );
      ref.invalidate(appUserProvider);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signUp(
    String fullName,
    String email,
    String password, {
    UserRole role = UserRole.student,
    String? qualification,
    String? experience,
    String? phoneNumber,
  }) async {
    if (role != UserRole.student && role != UserRole.teacher) {
      state = AsyncValue.error(
        ArgumentError('Only Student or Teacher registration is permitted.'),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(email, password);
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(fullName.trim());
        await ref
            .read(portalRepositoryProvider)
            .createRegisteredUser(
              uid: user.uid,
              name: fullName.trim(),
              email: email.trim(),
              role: role,
              qualification: qualification,
              experience: experience,
              phoneNumber: phoneNumber,
            );
      }
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final credential =
          await ref.read(authRepositoryProvider).signInWithGoogle();
      final user = credential?.user;
      if (user != null) {
        if (AdminConfig.isAdminUid(user.uid)) {
          await ref.read(authRepositoryProvider).signOut();
          throw AuthPortalException(
            'Admin accounts must sign in using Admin Password Login.',
          );
        }
        await ref
            .read(portalRepositoryProvider)
            .ensureGoogleStudentAccount(
              uid: user.uid,
              email: user.email ?? '',
              name: user.displayName ?? '',
            );
      }
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

Future<void> performSignOut(BuildContext context, WidgetRef ref) async {
  try {
    await FirebaseAuth.instance.signOut();
    await ref.read(authRepositoryProvider).signOut();

    // Invalidate cached user providers
    ref.invalidate(authStateProvider);
    ref.invalidate(appUserProvider);
    ref.invalidate(profileProvider);

    if (context.mounted) {
      context.go('/login');
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error signing out: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
