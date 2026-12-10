import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/admin_config.dart';
import '../core/constants.dart';
import '../core/models/app_user_model.dart';
import '../core/repositories/portal_repository.dart';
import '../models/profile_model.dart';
import '../repositories/user_repository.dart';
import 'auth_provider.dart';

final appUserProvider = StreamProvider<AppUserModel?>((ref) async* {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    yield null;
    return;
  }

  final portalRepo = ref.watch(portalRepositoryProvider);
  bool checkedBootstrap = false;

  await for (final appUser in portalRepo.streamUser(user.uid)) {
    if (appUser == null && !checkedBootstrap) {
      checkedBootstrap = true;
      if (AdminConfig.isAdminUid(user.uid)) {
        final adminDoc = await portalRepo.ensureAdminUserRecord(
          uid: user.uid,
          email: user.email ?? AdminConfig.adminEmail,
        );
        if (adminDoc != null) {
          yield adminDoc;
          continue;
        }
      } else {
        final migrated = await portalRepo.ensureLegacyStudentUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
        );
        if (migrated != null) {
          yield migrated;
          continue;
        }
      }
    }
    yield appUser;
  }
});

final profileProvider = StreamProvider<ProfileModel?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream.value(null);
  }
  final userRepository = ref.watch(userRepositoryProvider);
  return userRepository.profileStream(user.uid).map((profile) {
    if (profile == null && AppConstants.USE_MOCK_DATA) {
      return ProfileModel(
        uid: user.uid,
        fullName:
            user.displayName ?? (user.email?.split('@').first ?? 'Student'),
        branch: 'CSE',
        targetSemester: 'Semester 7',
        preferredRole: 'Software Engineer',
        targetCompanies: ['Google', 'Microsoft', 'Amazon'],
        createdAt: DateTime.now(),
      );
    }
    return profile;
  });
});
