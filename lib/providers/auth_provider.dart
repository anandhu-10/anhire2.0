import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../core/models/app_user_model.dart';
import '../core/repositories/portal_repository.dart';
import '../repositories/auth_repository.dart';
import 'user_provider.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges;
});

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(() {
  return AuthController();
});

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await ref.read(authRepositoryProvider).signInWithEmail(email, password);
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
