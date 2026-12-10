import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    await _firestore.collection('enrollments').doc(docId).set({
      'studentId': studentId,
      'subjectId': subjectId,
      'status': 'active',
      'enrolledAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeEnrollment({
    required String studentId,
    required String subjectId,
  }) async {
    final docId = '${subjectId}_$studentId';
    await _firestore.collection('enrollments').doc(docId).delete();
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
    final payload = session
        .copyWith(classId: docRef.id, meetingId: meetingId)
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
}
