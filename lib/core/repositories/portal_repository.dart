import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/admin_config.dart';
import '../models/app_user_model.dart';
import '../models/portal_models.dart';
import '../../models/profile_model.dart';

final portalRepositoryProvider = Provider<PortalRepository>((ref) {
  return PortalRepository(FirebaseFirestore.instance);
});

class PortalRepository {
  final FirebaseFirestore _firestore;

  PortalRepository(this._firestore);

  // ===========================================================================
  // USERS & TEACHER REQUESTS
  // ===========================================================================

  Stream<AppUserModel?> streamUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppUserModel.fromMap(doc.data()!, doc.id);
    });
  }

  Future<AppUserModel?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUserModel.fromMap(doc.data()!, doc.id);
  }

  /// Creates the initial user record during registration.
  /// Security rules enforce that only 'student' (status: 'active') or
  /// 'teacher' (status: 'pending') may be self-created.
  Future<void> createRegisteredUser({
    required String uid,
    required String name,
    required String email,
    required UserRole role,
    String? qualification,
    String? experience,
    String? phoneNumber,
  }) async {
    if (role != UserRole.student && role != UserRole.teacher) {
      throw ArgumentError('Public registration only supports student or teacher.');
    }

    final status =
        role == UserRole.student ? AccountStatus.active : AccountStatus.pending;
    final now = FieldValue.serverTimestamp();

    await _firestore.collection('users').doc(uid).set({
      'uid': uid,
      'name': name.trim(),
      'email': email.trim(),
      'role': role.value,
      'status': status.value,
      if (qualification != null && qualification.trim().isNotEmpty)
        'qualification': qualification.trim(),
      if (experience != null && experience.trim().isNotEmpty)
        'experience': experience.trim(),
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'permissions': <String>[],
      'onboardingCompleted': role != UserRole.student,
      'createdAt': now,
      'updatedAt': now,
    });

    if (role == UserRole.teacher) {
      await _firestore.collection('teacher_requests').doc(uid).set({
        'teacherId': uid,
        'name': name.trim(),
        'email': email.trim(),
        'qualification': qualification?.trim() ?? '',
        'experience': experience?.trim() ?? '',
        'phoneNumber': phoneNumber?.trim() ?? '',
        'status': AccountStatus.pending.value,
        'requestedAt': now,
      });
    }
  }

  /// Ensures legacy student accounts (who only had profiles/{uid} or lacked status)
  /// have a valid student + active users/{uid} document without altering non-student accounts.
  Future<AppUserModel?> ensureLegacyStudentUser({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    final userDoc = await _firestore.collection('users').doc(uid).get();
    if (userDoc.exists && userDoc.data() != null) {
      return AppUserModel.fromMap(userDoc.data()!, userDoc.id);
    }

    final profileDoc = await _firestore.collection('profiles').doc(uid).get();
    if (profileDoc.exists && profileDoc.data() != null) {
      final profile = ProfileModel.fromMap(profileDoc.data()!);
      final now = FieldValue.serverTimestamp();
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'name': profile.fullName.isNotEmpty
            ? profile.fullName
            : (displayName ?? email.split('@').first),
        'email': email,
        'role': UserRole.student.value,
        'status': AccountStatus.active.value,
        'permissions': <String>[],
        'onboardingCompleted': profile.isComplete,
        'createdAt': now,
        'updatedAt': now,
      });
      final created = await _firestore.collection('users').doc(uid).get();
      if (created.exists && created.data() != null) {
        return AppUserModel.fromMap(created.data()!, created.id);
      }
    }
    return null;
  }

  /// Ensures Google Sign-In users get a student + active user record if they are new.
  Future<void> ensureGoogleStudentAccount({
    required String uid,
    required String email,
    required String name,
  }) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) return;

    final now = FieldValue.serverTimestamp();
    await _firestore.collection('users').doc(uid).set({
      'uid': uid,
      'name': name.isNotEmpty ? name : email.split('@').first,
      'email': email,
      'role': UserRole.student.value,
      'status': AccountStatus.active.value,
      'permissions': <String>[],
      'onboardingCompleted': false,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> updateTeacherProfile({
    required String uid,
    required String name,
    required String qualification,
    required String experience,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'name': name.trim(),
      'qualification': qualification.trim(),
      'experience': experience.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AppUserModel>> streamAllUsers() {
    return _firestore.collection('users').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppUserModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<AppUserModel>> streamStudents() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'student')
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => AppUserModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => a.name.compareTo(b.name));
          return list;
        });
  }

  Stream<List<TeacherRequestModel>> streamTeacherRequests() {
    return _firestore.collection('teacher_requests').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => TeacherRequestModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
      return list;
    });
  }

  Stream<List<ProfileModel>> streamAllStudentProfiles() {
    return _firestore.collection('profiles').snapshots().map((snap) {
      return snap.docs.map((d) => ProfileModel.fromMap(d.data())).toList();
    });
  }

  // ===========================================================================
  // SUBJECTS & ENROLLMENTS
  // ===========================================================================

  Stream<List<SubjectModel>> streamSubjects() {
    return _firestore.collection('subjects').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => SubjectModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => a.subjectName.compareTo(b.subjectName));
      return list;
    });
  }

  Future<void> saveSubject(SubjectModel subject) async {
    final docRef = subject.subjectId.isNotEmpty
        ? _firestore.collection('subjects').doc(subject.subjectId)
        : _firestore.collection('subjects').doc();
    final data = subject.copyWith(subjectId: docRef.id).toMap();
    await docRef.set(data, SetOptions(merge: true));
  }

  Future<void> deleteSubject(String subjectId) async {
    await _firestore.collection('subjects').doc(subjectId).delete();
  }

  Stream<List<EnrollmentModel>> streamAllEnrollments() {
    return _firestore.collection('enrollments').snapshots().map((snap) {
      return snap.docs
          .map((d) => EnrollmentModel.fromMap(d.data(), d.id))
          .toList();
    });
  }

  Stream<List<EnrollmentModel>> streamStudentEnrollments(String studentId) {
    return _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((d) => EnrollmentModel.fromMap(d.data(), d.id))
              .where((e) => e.status == 'active')
              .toList();
        });
  }

  Future<void> enrollStudent({
    required String studentId,
    required String subjectId,
  }) async {
    final docId = '${subjectId}_$studentId';
    final batch = _firestore.batch();
    batch.set(_firestore.collection('enrollments').doc(docId), {
      'studentId': studentId,
      'subjectId': subjectId,
      'status': 'active',
      'enrolledAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _firestore.collection('subjects').doc(subjectId),
      {'studentIds': FieldValue.arrayUnion([studentId])},
      SetOptions(merge: true),
    );
    final classesSnap = await _firestore
        .collection('classes')
        .where('subjectId', isEqualTo: subjectId)
        .get();
    for (final c in classesSnap.docs) {
      batch.update(c.reference, {
        'studentIds': FieldValue.arrayUnion([studentId]),
      });
    }
    await batch.commit();
  }

  Future<void> removeEnrollment({
    required String studentId,
    required String subjectId,
  }) async {
    final docId = '${subjectId}_$studentId';
    final batch = _firestore.batch();
    batch.delete(_firestore.collection('enrollments').doc(docId));
    batch.set(
      _firestore.collection('subjects').doc(subjectId),
      {'studentIds': FieldValue.arrayRemove([studentId])},
      SetOptions(merge: true),
    );
    final classesSnap = await _firestore
        .collection('classes')
        .where('subjectId', isEqualTo: subjectId)
        .get();
    for (final c in classesSnap.docs) {
      batch.update(c.reference, {
        'studentIds': FieldValue.arrayRemove([studentId]),
      });
    }
    await batch.commit();
  }

  // ===========================================================================
  // CLASSES & LIVE CLASSROOM
  // ===========================================================================

  Stream<List<ClassSessionModel>> streamAllClasses() {
    return _firestore.collection('classes').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ClassSessionModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return list;
    });
  }

  /// Streams only classes authorized for [studentId] using security-rule-safe
  /// filtered queries (never an unfiltered collection read).
  Stream<List<ClassSessionModel>> streamStudentClasses({
    required String studentId,
    required List<String> enrolledSubjectIds,
  }) {
    if (studentId.isEmpty) return Stream.value([]);

    final uniqueSubjectIds = enrolledSubjectIds.toSet().toList();
    final controller = StreamController<List<ClassSessionModel>>();
    final Map<String, Map<String, ClassSessionModel>> buckets = {};
    final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> subs =
        [];

    void emitMerged() {
      if (controller.isClosed) return;
      final merged = <String, ClassSessionModel>{};
      for (final bucket in buckets.values) {
        merged.addAll(bucket);
      }
      final list = merged.values.toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      controller.add(list);
    }

    void listenQuery(
      String key,
      Query<Map<String, dynamic>> query, {
      bool fatalOnError = false,
    }) {
      final sub = query.snapshots().listen(
        (snap) {
          buckets[key] = {
            for (final d in snap.docs)
              d.id: ClassSessionModel.fromMap(d.data(), d.id),
          };
          emitMerged();
        },
        onError: (Object err, StackTrace st) {
          if (fatalOnError && !controller.isClosed) {
            controller.addError(err, st);
          }
        },
      );
      subs.add(sub);
    }

    // 1. Primary security-rule-guaranteed query on studentIds array
    listenQuery(
      'direct_$studentId',
      _firestore
          .collection('classes')
          .where('studentIds', arrayContains: studentId),
      fatalOnError: true,
    );

    // 2. Subject-filtered queries for enrolled subjects (backward compatibility)
    for (final subjId in uniqueSubjectIds) {
      listenQuery(
        'subject_$subjId',
        _firestore
            .collection('classes')
            .where('subjectId', isEqualTo: subjId),
      );
    }

    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
      await controller.close();
    };

    return controller.stream;
  }

  Stream<List<ClassSessionModel>> streamTeacherClasses(String teacherId) {
    return _firestore
        .collection('classes')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => ClassSessionModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
          return list;
        });
  }

  Stream<ClassSessionModel?> streamClassById(String classId) {
    return _firestore.collection('classes').doc(classId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return ClassSessionModel.fromMap(doc.data()!, doc.id);
    });
  }

  Future<String> createOrUpdateClass(ClassSessionModel session) async {
    final docRef = session.classId.isNotEmpty
        ? _firestore.collection('classes').doc(session.classId)
        : _firestore.collection('classes').doc();
    final meetingId = session.meetingId.isNotEmpty
        ? session.meetingId
        : 'anhire-class-${docRef.id}';

    // Populate enrolled studentIds so students can query authorized classes cleanly
    List<String> studentIds = session.studentIds;
    if (studentIds.isEmpty && session.subjectId.isNotEmpty) {
      try {
        final enrollSnap = await _firestore
            .collection('enrollments')
            .where('subjectId', isEqualTo: session.subjectId)
            .get();
        studentIds = enrollSnap.docs
            .where((d) => d.data()['status'] == 'active')
            .map((d) => d.data()['studentId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
      } catch (_) {}
    }

    final payload = session
        .copyWith(
          classId: docRef.id,
          meetingId: meetingId,
          studentIds: studentIds,
        )
        .toMap();
    await docRef.set(payload, SetOptions(merge: true));
    return docRef.id;
  }

  Future<void> cancelClass(String classId) async {
    await _firestore.collection('classes').doc(classId).update({
      'status': 'cancelled',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ClassroomMessageModel>> streamClassMessages(String classId) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((d) => ClassroomMessageModel.fromMap(d.data(), d.id))
              .toList();
        });
  }

  Future<void> sendClassMessage({
    required String classId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _firestore
        .collection('classes')
        .doc(classId)
        .collection('messages')
        .add({
          'senderId': senderId,
          'senderName': senderName,
          'senderRole': senderRole,
          'text': trimmed,
          'sentAt': FieldValue.serverTimestamp(),
        });
  }

  Stream<List<ClassroomParticipantModel>> streamClassParticipants(
    String classId,
  ) {
    return _firestore
        .collection('classes')
        .doc(classId)
        .collection('participants')
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => ClassroomParticipantModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) {
            if (a.role == 'teacher' && b.role != 'teacher') return -1;
            if (a.role != 'teacher' && b.role == 'teacher') return 1;
            return a.name.compareTo(b.name);
          });
          return list;
        });
  }

  Future<void> updateParticipantMediaState({
    required String classId,
    required String uid,
    bool? isMuted,
    bool? isCameraOn,
    bool? canSpeak,
  }) async {
    final updates = <String, dynamic>{};
    if (isMuted != null) updates['isMuted'] = isMuted;
    if (isCameraOn != null) updates['isCameraOn'] = isCameraOn;
    if (canSpeak != null) updates['canSpeak'] = canSpeak;
    if (updates.isEmpty) return;

    await _firestore
        .collection('classes')
        .doc(classId)
        .collection('participants')
        .doc(uid)
        .set(updates, SetOptions(merge: true));
  }

  // ===========================================================================
  // ATTENDANCE
  // ===========================================================================

  Stream<List<AttendanceModel>> streamStudentAttendance(String studentId) {
    return _firestore
        .collection('attendance')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => AttendanceModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
          return list;
        });
  }

  Stream<List<AttendanceModel>> streamTeacherAttendance(String teacherId) {
    return _firestore
        .collection('attendance')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => AttendanceModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
          return list;
        });
  }

  Stream<List<AttendanceModel>> streamAllAttendance() {
    return _firestore.collection('attendance').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AttendanceModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
      return list;
    });
  }

  // ===========================================================================
  // QUESTION PAPERS & QUESTION BANK
  // ===========================================================================

  Stream<List<QuestionPaperModel>> streamAllQuestionPapers() {
    return _firestore.collection('question_papers').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => QuestionPaperModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<QuestionPaperModel>> streamTeacherQuestionPapers(
    String teacherId,
  ) {
    return _firestore
        .collection('question_papers')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => QuestionPaperModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<String> saveQuestionPaper(QuestionPaperModel paper) async {
    final docRef = paper.paperId.isNotEmpty
        ? _firestore.collection('question_papers').doc(paper.paperId)
        : _firestore.collection('question_papers').doc();
    final map = paper.toMap();
    map['paperId'] = docRef.id;
    map['updatedAt'] = FieldValue.serverTimestamp();
    await docRef.set(map, SetOptions(merge: true));
    return docRef.id;
  }

  Stream<List<QuestionBankItemModel>> streamAllQuestionBank() {
    return _firestore.collection('question_bank').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => QuestionBankItemModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<QuestionBankItemModel>> streamTeacherQuestionBank(
    String teacherId,
  ) {
    return _firestore
        .collection('question_bank')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => QuestionBankItemModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<QuestionBankItemModel>> streamPublishedQuestionBank() {
    return _firestore
        .collection('question_bank')
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => QuestionBankItemModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<String> saveQuestionBankItem(QuestionBankItemModel item) async {
    final docRef = item.questionId.isNotEmpty
        ? _firestore.collection('question_bank').doc(item.questionId)
        : _firestore.collection('question_bank').doc();
    final map = item.copyWith(questionId: docRef.id).toMap();
    await docRef.set(map, SetOptions(merge: true));
    return docRef.id;
  }

  Future<void> deleteQuestionBankItem(String questionId) async {
    await _firestore.collection('question_bank').doc(questionId).delete();
  }

  // ===========================================================================
  // ADMIN OPERATIONS (Authenticated Admin UID + Firestore Rules Enforced)
  // ===========================================================================

  /// Ensures the fixed Admin UID has a matching Firestore user document.
  Future<AppUserModel?> ensureAdminUserRecord({
    required String uid,
    required String email,
  }) async {
    if (!AdminConfig.isAdminUid(uid)) {
      throw StateError('UID does not match configured Admin UID.');
    }

    final docRef = _firestore.collection('users').doc(uid);
    final existing = await docRef.get();
    final now = FieldValue.serverTimestamp();

    if (!existing.exists) {
      await docRef.set({
        'uid': uid,
        'name': 'Platform Admin',
        'email': email,
        'role': UserRole.admin.value,
        'status': AccountStatus.active.value,
        'permissions': const ['all'],
        'onboardingCompleted': true,
        'createdAt': now,
        'updatedAt': now,
      });
    } else {
      await docRef.update({
        'email': email,
        'updatedAt': now,
      });
    }

    final refreshed = await docRef.get();
    if (!refreshed.exists || refreshed.data() == null) return null;
    return AppUserModel.fromMap(refreshed.data()!, refreshed.id);
  }

  Future<void> reviewTeacher({
    required String teacherId,
    required String adminUid,
    required String action, // approve, reject, suspend, reactivate
    String? reason,
  }) async {
    if (!AdminConfig.isAdminUid(adminUid)) {
      throw StateError('Only the configured Admin can review teacher accounts.');
    }

    const statusMap = {
      'approve': 'approved',
      'reject': 'rejected',
      'suspend': 'suspended',
      'reactivate': 'approved',
    };

    final nextStatus = statusMap[action.trim().toLowerCase()];
    if (nextStatus == null) {
      throw ArgumentError('Invalid teacher review action: $action');
    }

    final userRef = _firestore.collection('users').doc(teacherId);
    final reqRef = _firestore.collection('teacher_requests').doc(teacherId);
    final now = FieldValue.serverTimestamp();

    final userUpdates = <String, dynamic>{
      'status': nextStatus,
      'updatedAt': now,
    };
    final reqUpdates = <String, dynamic>{
      'status': nextStatus,
    };

    if (nextStatus == 'approved') {
      userUpdates['approvedBy'] = adminUid;
      userUpdates['approvedAt'] = now;
      reqUpdates['approvedBy'] = adminUid;
      reqUpdates['approvedAt'] = now;
    }
    if (reason != null && reason.trim().isNotEmpty) {
      reqUpdates['rejectionReason'] = reason.trim();
    }

    final batch = _firestore.batch();
    batch.update(userRef, userUpdates);
    batch.set(reqRef, reqUpdates, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> updateUserAccount({
    required String targetUid,
    required String adminUid,
    String? status,
    List<String>? permissions,
  }) async {
    if (!AdminConfig.isAdminUid(adminUid)) {
      throw StateError('Only the configured Admin can manage user accounts.');
    }
    if (targetUid == adminUid) {
      throw StateError('Admin cannot modify their own privileged account.');
    }

    final targetRef = _firestore.collection('users').doc(targetUid);
    final targetSnap = await targetRef.get();
    if (!targetSnap.exists) {
      throw StateError('Target user not found.');
    }

    final targetRole = targetSnap.data()?['role']?.toString() ?? '';
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (status != null) updates['status'] = status;
    if (permissions != null) updates['permissions'] = permissions;

    final batch = _firestore.batch();
    batch.update(targetRef, updates);
    if (targetRole == 'teacher' && status != null) {
      batch.set(
        _firestore.collection('teacher_requests').doc(targetUid),
        {'status': status},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> reviewQuestionBankItem({
    required String questionId,
    required String adminUid,
    required String status,
  }) async {
    if (!AdminConfig.isAdminUid(adminUid)) {
      throw StateError('Only the configured Admin can review questions.');
    }
    await _firestore.collection('question_bank').doc(questionId).update({
      'status': status,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // LIVE CLASSROOM LIFECYCLE & ATTENDANCE (Spark-Compatible Firestore Ops)
  // ===========================================================================

  Future<void> startLiveClass(String classId) async {
    final classRef = _firestore.collection('classes').doc(classId);
    final snap = await classRef.get();
    if (!snap.exists || snap.data() == null) {
      throw StateError('Class not found.');
    }
    final data = snap.data()!;
    final status = data['status']?.toString() ?? '';
    if (status == 'cancelled' || status == 'completed') {
      throw StateError('Cannot start a $status class.');
    }
    final meetingId =
        (data['meetingId']?.toString().isNotEmpty == true)
            ? data['meetingId'].toString()
            : 'anhire-class-$classId';

    await classRef.update({
      'status': 'live',
      'meetingId': meetingId,
      if (data['startedAt'] == null) 'startedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> endLiveClass(String classId) async {
    final classRef = _firestore.collection('classes').doc(classId);
    final now = DateTime.now();

    await classRef.update({
      'status': 'completed',
      'endedAt': Timestamp.fromDate(now),
      'activeParticipantsCount': 0,
    });

    final openAttendance = await _firestore
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .get();
    final participantsSnap = await classRef.collection('participants').get();

    final batch = _firestore.batch();
    for (final doc in openAttendance.docs) {
      final att = doc.data();
      if (att['leftAt'] == null) {
        final joinedVal = att['joinedAt'];
        final joinedAt =
            joinedVal is Timestamp ? joinedVal.toDate() : now;
        final duration = AttendanceModel.computeDurationSeconds(joinedAt, now);
        batch.update(doc.reference, {
          'leftAt': Timestamp.fromDate(now),
          'duration': duration,
        });
      }
    }
    for (final p in participantsSnap.docs) {
      batch.delete(p.reference);
    }
    await batch.commit();
  }

  Future<String> joinLiveClass({
    required String classId,
    required AppUserModel user,
  }) async {
    final classRef = _firestore.collection('classes').doc(classId);
    final participantRef = classRef.collection('participants').doc(user.uid);
    final attendanceRef =
        _firestore.collection('attendance').doc('${classId}_${user.uid}');

    return await _firestore.runTransaction((tx) async {
      final classSnap = await tx.get(classRef);
      if (!classSnap.exists || classSnap.data() == null) {
        throw StateError('Class not found.');
      }
      final data = classSnap.data()!;
      final subjectId = data['subjectId']?.toString() ?? '';
      final teacherId = data['teacherId']?.toString() ?? '';
      final classStatus = data['status']?.toString() ?? '';
      final maxParticipants = (data['maxParticipants'] as num?)?.toInt() ?? 50;
      final activeCount =
          (data['activeParticipantsCount'] as num?)?.toInt() ?? 0;
      final meetingId =
          (data['meetingId']?.toString().isNotEmpty == true)
              ? data['meetingId'].toString()
              : 'anhire-class-$classId';

      final isTeacherOwner =
          user.isTeacherApproved && teacherId == user.uid;
      final isAdmin = AdminConfig.isAdminUid(user.uid);
      final isStudent = user.isStudentActive;

      if (!isTeacherOwner && !isAdmin && !isStudent) {
        throw StateError('Your account is not permitted to join this class.');
      }

      if (isStudent) {
        if (classStatus != 'live') {
          throw StateError('This class is not currently live.');
        }
        final enrollSnap = await tx.get(
          _firestore.collection('enrollments').doc('${subjectId}_${user.uid}'),
        );
        if (!enrollSnap.exists || enrollSnap.data()?['status'] != 'active') {
          throw StateError('You are not enrolled in this subject.');
        }
      }

      final partSnap = await tx.get(participantRef);
      if (!partSnap.exists && !isTeacherOwner && !isAdmin) {
        if (activeCount >= maxParticipants) {
          throw StateError(
            'Classroom is at full capacity ($maxParticipants participants).',
          );
        }
      }

      final now = FieldValue.serverTimestamp();
      tx.set(participantRef, {
        'uid': user.uid,
        'name': user.name.isNotEmpty ? user.name : user.email,
        'role': user.role.value,
        'isMuted': !isTeacherOwner,
        'isCameraOn': isTeacherOwner,
        'canSpeak': true,
        'joinedAt': now,
      }, SetOptions(merge: true));

      if (!partSnap.exists) {
        tx.update(classRef, {'activeParticipantsCount': activeCount + 1});
      }

      if (isStudent) {
        tx.set(attendanceRef, {
          'classId': classId,
          'subjectId': subjectId,
          'teacherId': teacherId,
          'studentId': user.uid,
          'studentName': user.name.isNotEmpty ? user.name : user.email,
          'joinedAt': now,
          'leftAt': null,
          'duration': 0,
        }, SetOptions(merge: true));
      }

      return meetingId;
    });
  }

  Future<void> leaveLiveClass({
    required String classId,
    required String uid,
  }) async {
    final classRef = _firestore.collection('classes').doc(classId);
    final participantRef = classRef.collection('participants').doc(uid);
    final attendanceRef =
        _firestore.collection('attendance').doc('${classId}_$uid');
    final now = DateTime.now();

    await _firestore.runTransaction((tx) async {
      final classSnap = await tx.get(classRef);
      final partSnap = await tx.get(participantRef);
      final attSnap = await tx.get(attendanceRef);

      if (partSnap.exists) {
        tx.delete(participantRef);
        if (classSnap.exists && classSnap.data() != null) {
          final currentCount =
              (classSnap.data()!['activeParticipantsCount'] as num?)?.toInt() ??
                  0;
          tx.update(classRef, {
            'activeParticipantsCount': currentCount > 0 ? currentCount - 1 : 0,
          });
        }
      }

      if (attSnap.exists && attSnap.data() != null) {
        final attData = attSnap.data()!;
        final joinedVal = attData['joinedAt'];
        final joinedAt =
            joinedVal is Timestamp ? joinedVal.toDate() : now;
        final prevDuration = (attData['duration'] as num?)?.toInt() ?? 0;
        final computed = AttendanceModel.computeDurationSeconds(joinedAt, now);
        tx.update(attendanceRef, {
          'leftAt': Timestamp.fromDate(now),
          'duration': computed > prevDuration ? computed : prevDuration,
        });
      }
    });
  }
}
