import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final backendApiServiceProvider = Provider<BackendApiService>((ref) {
  return BackendApiService();
});

class BackendApiException implements Exception {
  final int statusCode;
  final String message;

  BackendApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class BackendApiService {
  static const String _defaultBaseUrl =
      'https://us-central1-anhire-50fca.cloudfunctions.net/api';

  final http.Client _httpClient;
  final FirebaseAuth _auth;

  BackendApiService({http.Client? httpClient, FirebaseAuth? auth})
    : _httpClient = httpClient ?? http.Client(),
      _auth = auth ?? FirebaseAuth.instance;

  String get _baseUrl {
    try {
      final envUrl = dotenv.env['CLOUD_FUNCTIONS_BASE_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) {
        return envUrl.endsWith('/')
            ? envUrl.substring(0, envUrl.length - 1)
            : envUrl;
      }
    } catch (_) {}
    return _defaultBaseUrl;
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw BackendApiException(401, 'Authentication required.');
    }

    final token = await user.getIdToken(true);
    final uri = Uri.parse('$_baseUrl$path');

    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 25));

    Map<String, dynamic> decoded = {};
    try {
      if (response.body.isNotEmpty) {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final errorMsg =
        decoded['error']?.toString() ??
        decoded['message']?.toString() ??
        'Request failed with status ${response.statusCode}';
    debugPrint('BackendApiService $path error [${response.statusCode}]: $errorMsg');
    throw BackendApiException(response.statusCode, errorMsg);
  }

  // --- ADMIN: Teacher Approval Management ---

  Future<void> reviewTeacher({
    required String teacherId,
    required String action, // approve, reject, suspend, reactivate
    String? reason,
  }) async {
    await _post('/admin/teachers/review', {
      'teacherId': teacherId,
      'action': action,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
  }

  // --- ADMIN: User Management ---

  Future<void> updateUserAccount({
    required String targetUid,
    String? status, // active, deactivated, suspended, approved
    List<String>? permissions,
  }) async {
    await _post('/admin/users/manage', {
      'targetUid': targetUid,
      if (status != null) 'status': status,
      if (permissions != null) 'permissions': permissions,
    });
  }

  // --- ADMIN: Question Bank Approval & Publishing ---

  Future<void> reviewQuestionBankItem({
    required String questionId,
    required String status, // approved, rejected, published, draft
  }) async {
    await _post('/admin/questions/review', {
      'questionId': questionId,
      'status': status,
    });
  }

  // --- LIVE CLASSROOM: Trusted Lifecycle & Capacity Enforcement ---

  Future<Map<String, dynamic>> startLiveClass(String classId) async {
    return await _post('/classes/start', {'classId': classId});
  }

  Future<Map<String, dynamic>> endLiveClass(String classId) async {
    return await _post('/classes/end', {'classId': classId});
  }

  Future<Map<String, dynamic>> joinLiveClass(String classId) async {
    return await _post('/classes/join', {'classId': classId});
  }

  Future<Map<String, dynamic>> leaveLiveClass(String classId) async {
    return await _post('/classes/leave', {'classId': classId});
  }
}
