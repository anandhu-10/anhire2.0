import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Non-secret Admin configuration for Firebase Spark-plan authentication.
///
/// The Admin password is NEVER stored here or in Firestore; it is entered at
/// login time and verified directly by Firebase Email/Password Authentication.
class AdminConfig {
  /// Fixed Admin email (non-secret) configured via --dart-define or .env.
  static const String defaultAdminEmail = String.fromEnvironment(
    'ADMIN_EMAIL',
    defaultValue: 'anandhuanil101225@gmail.com',
  );

  /// Fixed Admin Firebase Auth UID configured via --dart-define or .env.
  static const String defaultAdminUid = String.fromEnvironment(
    'ADMIN_UID',
    defaultValue: 'C0CDWmFo6PVJNjJCJjLeD93Uq273',
  );

  static String get adminEmail {
    try {
      final envVal = dotenv.env['ADMIN_EMAIL']?.trim();
      if (envVal != null && envVal.isNotEmpty) return envVal;
    } catch (_) {}
    return defaultAdminEmail;
  }

  static String get adminUid {
    try {
      final envVal = dotenv.env['ADMIN_UID']?.trim();
      if (envVal != null && envVal.isNotEmpty) return envVal;
    } catch (_) {}
    return defaultAdminUid;
  }

  static bool get isConfigured =>
      adminEmail.isNotEmpty &&
      adminUid.isNotEmpty &&
      adminUid != 'REPLACE_WITH_FIREBASE_ADMIN_UID';

  /// Verifies that [uid] matches the preconfigured Admin UID.
  static bool isAdminUid(String? uid, {String? overrideAdminUid}) {
    if (uid == null || uid.isEmpty) return false;
    final configured = overrideAdminUid ?? adminUid;
    if (configured.isEmpty ||
        configured == 'REPLACE_WITH_FIREBASE_ADMIN_UID') {
      return false;
    }
    return uid == configured;
  }
}
