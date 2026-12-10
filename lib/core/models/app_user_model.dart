import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
  admin,
  unknown;

  static UserRole fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'student':
        return UserRole.student;
      case 'teacher':
        return UserRole.teacher;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.unknown;
    }
  }

  String get value => name;

  String get label {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.teacher:
        return 'Teacher';
      case UserRole.admin:
        return 'Admin';
      case UserRole.unknown:
        return 'Unknown';
    }
  }
}

enum AccountStatus {
  active,
  pending,
  approved,
  rejected,
  suspended,
  deactivated,
  unknown;

  static AccountStatus fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'active':
        return AccountStatus.active;
      case 'pending':
        return AccountStatus.pending;
      case 'approved':
        return AccountStatus.approved;
      case 'rejected':
        return AccountStatus.rejected;
      case 'suspended':
        return AccountStatus.suspended;
      case 'deactivated':
        return AccountStatus.deactivated;
      default:
        return AccountStatus.unknown;
    }
  }

  String get value => name;

  String get label {
    switch (this) {
      case AccountStatus.active:
        return 'Active';
      case AccountStatus.pending:
        return 'Pending Approval';
      case AccountStatus.approved:
        return 'Approved';
      case AccountStatus.rejected:
        return 'Rejected';
      case AccountStatus.suspended:
        return 'Suspended';
      case AccountStatus.deactivated:
        return 'Deactivated';
      case AccountStatus.unknown:
        return 'Unknown';
    }
  }
}

class AppUserModel {
  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final AccountStatus status;
  final String? qualification;
  final String? experience;
  final String? phoneNumber;
  final List<String> permissions;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool onboardingCompleted;

  const AppUserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.qualification,
    this.experience,
    this.phoneNumber,
    this.permissions = const [],
    this.approvedBy,
    this.approvedAt,
    required this.createdAt,
    required this.updatedAt,
    this.onboardingCompleted = false,
  });

  bool get isStudentActive =>
      role == UserRole.student && status == AccountStatus.active;

  bool get isTeacherApproved =>
      role == UserRole.teacher &&
      (status == AccountStatus.approved || status == AccountStatus.active);

  bool get isTeacherPending =>
      role == UserRole.teacher && status == AccountStatus.pending;

  bool get isTeacherBlocked =>
      role == UserRole.teacher &&
      (status == AccountStatus.rejected ||
          status == AccountStatus.suspended ||
          status == AccountStatus.deactivated);

  bool get isAdminActive =>
      role == UserRole.admin && status == AccountStatus.active;

  bool get isDeactivatedOrBlocked =>
      status == AccountStatus.rejected ||
      status == AccountStatus.suspended ||
      status == AccountStatus.deactivated;

  AppUserModel copyWith({
    String? uid,
    String? name,
    String? email,
    UserRole? role,
    AccountStatus? status,
    String? qualification,
    String? experience,
    String? phoneNumber,
    List<String>? permissions,
    String? approvedBy,
    DateTime? approvedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? onboardingCompleted,
  }) {
    return AppUserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      qualification: qualification ?? this.qualification,
      experience: experience ?? this.experience,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      permissions: permissions ?? this.permissions,
      approvedBy: approvedBy ?? this.approvedBy,
      approvedAt: approvedAt ?? this.approvedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  static DateTime _parseDate(dynamic val, {DateTime? fallback}) {
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val) ?? (fallback ?? DateTime.now());
    return fallback ?? DateTime.now();
  }

  static DateTime? _parseNullableDate(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    return null;
  }

  factory AppUserModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final role = UserRole.fromString(map['role']?.toString());
    final rawStatus = map['status']?.toString();
    // Legacy student records created before status existed default to active.
    final status = (rawStatus == null || rawStatus.isEmpty)
        ? (role == UserRole.student
              ? AccountStatus.active
              : AccountStatus.unknown)
        : AccountStatus.fromString(rawStatus);

    return AppUserModel(
      uid: docId ?? map['uid']?.toString() ?? '',
      name: map['name']?.toString() ?? map['fullName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: role,
      status: status,
      qualification: map['qualification']?.toString(),
      experience: map['experience']?.toString(),
      phoneNumber: map['phoneNumber']?.toString(),
      permissions: (map['permissions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      approvedBy: map['approvedBy']?.toString(),
      approvedAt: _parseNullableDate(map['approvedAt']),
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      onboardingCompleted: map['onboardingCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role.value,
      'status': status.value,
      if (qualification != null) 'qualification': qualification,
      if (experience != null) 'experience': experience,
      if (phoneNumber != null) 'phoneNumber': phoneNumber,
      'permissions': permissions,
      if (approvedBy != null) 'approvedBy': approvedBy,
      if (approvedAt != null) 'approvedAt': Timestamp.fromDate(approvedAt!),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'onboardingCompleted': onboardingCompleted,
    };
  }
}

class TeacherRequestModel {
  final String teacherId;
  final String name;
  final String email;
  final String qualification;
  final String experience;
  final String phoneNumber;
  final AccountStatus status;
  final DateTime requestedAt;
  final String? approvedBy;
  final DateTime? approvedAt;
  final String? rejectionReason;

  const TeacherRequestModel({
    required this.teacherId,
    required this.name,
    required this.email,
    required this.qualification,
    required this.experience,
    this.phoneNumber = '',
    required this.status,
    required this.requestedAt,
    this.approvedBy,
    this.approvedAt,
    this.rejectionReason,
  });

  factory TeacherRequestModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    return TeacherRequestModel(
      teacherId: docId ?? map['teacherId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      qualification: map['qualification']?.toString() ?? '',
      experience: map['experience']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? '',
      status: AccountStatus.fromString(map['status']?.toString() ?? 'pending'),
      requestedAt: parseDate(map['requestedAt']),
      approvedBy: map['approvedBy']?.toString(),
      approvedAt: parseNullableDate(map['approvedAt']),
      rejectionReason: map['rejectionReason']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teacherId': teacherId,
      'name': name,
      'email': email,
      'qualification': qualification,
      'experience': experience,
      if (phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
      'status': status.value,
      'requestedAt': Timestamp.fromDate(requestedAt),
      if (approvedBy != null) 'approvedBy': approvedBy,
      if (approvedAt != null) 'approvedAt': Timestamp.fromDate(approvedAt!),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
    };
  }
}
