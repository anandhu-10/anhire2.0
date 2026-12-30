import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _parseTimestamp(dynamic val, {DateTime? fallback}) {
  if (val is Timestamp) return val.toDate();
  if (val is DateTime) return val;
  if (val is String) return DateTime.tryParse(val) ?? (fallback ?? DateTime.now());
  return fallback ?? DateTime.now();
}

DateTime? _parseNullableTimestamp(dynamic val) {
  if (val == null) return null;
  if (val is Timestamp) return val.toDate();
  if (val is DateTime) return val;
  if (val is String) return DateTime.tryParse(val);
  return null;
}

class SubjectModel {
  final String subjectId;
  final String subjectName;
  final String code;
  final String description;
  final List<String> teacherIds;
  final List<String> studentIds;
  final bool isActive;
  final DateTime createdAt;

  const SubjectModel({
    required this.subjectId,
    required this.subjectName,
    this.code = '',
    required this.description,
    this.teacherIds = const [],
    this.studentIds = const [],
    this.isActive = true,
    required this.createdAt,
  });

  SubjectModel copyWith({
    String? subjectId,
    String? subjectName,
    String? code,
    String? description,
    List<String>? teacherIds,
    List<String>? studentIds,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return SubjectModel(
      subjectId: subjectId ?? this.subjectId,
      subjectName: subjectName ?? this.subjectName,
      code: code ?? this.code,
      description: description ?? this.description,
      teacherIds: teacherIds ?? this.teacherIds,
      studentIds: studentIds ?? this.studentIds,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory SubjectModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    return SubjectModel(
      subjectId: docId ?? map['subjectId']?.toString() ?? '',
      subjectName: map['subjectName']?.toString() ?? '',
      code: map['code']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      teacherIds: (map['teacherIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      studentIds: (map['studentIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _parseTimestamp(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subjectId': subjectId,
      'subjectName': subjectName,
      'code': code,
      'description': description,
      'teacherIds': teacherIds,
      'studentIds': studentIds,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class EnrollmentModel {
  final String id;
  final String studentId;
  final String subjectId;
  final DateTime enrolledAt;
  final String status; // active, dropped

  const EnrollmentModel({
    required this.id,
    required this.studentId,
    required this.subjectId,
    required this.enrolledAt,
    this.status = 'active',
  });

  factory EnrollmentModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    return EnrollmentModel(
      id: docId ?? map['id']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      subjectId: map['subjectId']?.toString() ?? '',
      enrolledAt: _parseTimestamp(map['enrolledAt']),
      status: map['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'subjectId': subjectId,
      'enrolledAt': Timestamp.fromDate(enrolledAt),
      'status': status,
    };
  }
}

class ClassSessionModel {
  final String classId;
  final String subjectId;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final int duration; // minutes
  final String status; // scheduled, live, completed, cancelled
  final String meetingProvider; // jitsi
  final String meetingId;
  final int maxParticipants;
  final int activeParticipantsCount;
  final List<String> studentIds;
  final DateTime? startedAt;
  final DateTime? endedAt;

  const ClassSessionModel({
    required this.classId,
    required this.subjectId,
    this.subjectName = '',
    required this.teacherId,
    this.teacherName = '',
    required this.title,
    required this.description,
    required this.scheduledAt,
    required this.duration,
    required this.status,
    this.meetingProvider = 'jitsi',
    required this.meetingId,
    this.maxParticipants = 50,
    this.activeParticipantsCount = 0,
    this.studentIds = const [],
    this.startedAt,
    this.endedAt,
  });

  bool get isLive => status == 'live';
  bool get isScheduled => status == 'scheduled';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isFull => activeParticipantsCount >= maxParticipants;

  ClassSessionModel copyWith({
    String? classId,
    String? subjectId,
    String? subjectName,
    String? teacherId,
    String? teacherName,
    String? title,
    String? description,
    DateTime? scheduledAt,
    int? duration,
    String? status,
    String? meetingProvider,
    String? meetingId,
    int? maxParticipants,
    int? activeParticipantsCount,
    List<String>? studentIds,
    DateTime? startedAt,
    DateTime? endedAt,
  }) {
    return ClassSessionModel(
      classId: classId ?? this.classId,
      subjectId: subjectId ?? this.subjectId,
      subjectName: subjectName ?? this.subjectName,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      duration: duration ?? this.duration,
      status: status ?? this.status,
      meetingProvider: meetingProvider ?? this.meetingProvider,
      meetingId: meetingId ?? this.meetingId,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      activeParticipantsCount:
          activeParticipantsCount ?? this.activeParticipantsCount,
      studentIds: studentIds ?? this.studentIds,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }

  factory ClassSessionModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final id = docId ?? map['classId']?.toString() ?? '';
    return ClassSessionModel(
      classId: id,
      subjectId: map['subjectId']?.toString() ?? '',
      subjectName: map['subjectName']?.toString() ?? '',
      teacherId: map['teacherId']?.toString() ?? '',
      teacherName: map['teacherName']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      scheduledAt: _parseTimestamp(map['scheduledAt']),
      duration: (map['duration'] as num?)?.toInt() ?? 60,
      status: map['status']?.toString() ?? 'scheduled',
      meetingProvider: map['meetingProvider']?.toString() ?? 'jitsi',
      meetingId: map['meetingId']?.toString() ?? 'anhire-$id',
      maxParticipants: (map['maxParticipants'] as num?)?.toInt() ?? 50,
      activeParticipantsCount:
          (map['activeParticipantsCount'] as num?)?.toInt() ?? 0,
      studentIds: (map['studentIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      startedAt: _parseNullableTimestamp(map['startedAt']),
      endedAt: _parseNullableTimestamp(map['endedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classId': classId,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'description': description,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'duration': duration,
      'status': status,
      'meetingProvider': meetingProvider,
      'meetingId': meetingId,
      'maxParticipants': maxParticipants,
      'activeParticipantsCount': activeParticipantsCount,
      'studentIds': studentIds,
      if (startedAt != null) 'startedAt': Timestamp.fromDate(startedAt!),
      if (endedAt != null) 'endedAt': Timestamp.fromDate(endedAt!),
    };
  }
}

class AttendanceModel {
  final String id;
  final String classId;
  final String subjectId;
  final String teacherId;
  final String studentId;
  final String studentName;
  final DateTime joinedAt;
  final DateTime? leftAt;
  final int duration; // seconds

  const AttendanceModel({
    required this.id,
    required this.classId,
    this.subjectId = '',
    this.teacherId = '',
    required this.studentId,
    this.studentName = '',
    required this.joinedAt,
    this.leftAt,
    this.duration = 0,
  });

  static int computeDurationSeconds(DateTime joinedAt, DateTime? leftAt) {
    if (leftAt == null) return 0;
    final diff = leftAt.difference(joinedAt).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final joined = _parseTimestamp(map['joinedAt']);
    final left = _parseNullableTimestamp(map['leftAt']);
    final rawDuration = (map['duration'] as num?)?.toInt();
    return AttendanceModel(
      id: docId ?? map['id']?.toString() ?? '',
      classId: map['classId']?.toString() ?? '',
      subjectId: map['subjectId']?.toString() ?? '',
      teacherId: map['teacherId']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      studentName: map['studentName']?.toString() ?? '',
      joinedAt: joined,
      leftAt: left,
      duration: rawDuration ?? computeDurationSeconds(joined, left),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classId': classId,
      'subjectId': subjectId,
      'teacherId': teacherId,
      'studentId': studentId,
      'studentName': studentName,
      'joinedAt': Timestamp.fromDate(joinedAt),
      if (leftAt != null) 'leftAt': Timestamp.fromDate(leftAt!),
      'duration': duration,
    };
  }
}

class QuestionPaperModel {
  final String paperId;
  final String subjectId;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String title;
  final String fileName;
  final String? pdfUrl;
  final String extractedText;
  final String status; // draft, pending_approval, approved, rejected, published
  final DateTime createdAt;
  final DateTime updatedAt;

  const QuestionPaperModel({
    required this.paperId,
    required this.subjectId,
    this.subjectName = '',
    required this.teacherId,
    this.teacherName = '',
    required this.title,
    required this.fileName,
    this.pdfUrl,
    required this.extractedText,
    this.status = 'draft',
    required this.createdAt,
    required this.updatedAt,
  });

  factory QuestionPaperModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    return QuestionPaperModel(
      paperId: docId ?? map['paperId']?.toString() ?? '',
      subjectId: map['subjectId']?.toString() ?? '',
      subjectName: map['subjectName']?.toString() ?? '',
      teacherId: map['teacherId']?.toString() ?? '',
      teacherName: map['teacherName']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      fileName: map['fileName']?.toString() ?? '',
      pdfUrl: map['pdfUrl']?.toString(),
      extractedText: map['extractedText']?.toString() ?? '',
      status: map['status']?.toString() ?? 'draft',
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'paperId': paperId,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'fileName': fileName,
      if (pdfUrl != null) 'pdfUrl': pdfUrl,
      'extractedText': extractedText,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class QuestionBankItemModel {
  final String questionId;
  final String subjectId;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String? paperId;
  final String question;
  final List<String> options;
  final int correctAnswer; // 0-based index
  final String explanation;
  final int marks;
  final String difficulty;
  final String status; // draft, pending_approval, approved, rejected, published
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  const QuestionBankItemModel({
    required this.questionId,
    required this.subjectId,
    this.subjectName = '',
    required this.teacherId,
    this.teacherName = '',
    this.paperId,
    required this.question,
    required this.options,
    required this.correctAnswer,
    this.explanation = '',
    this.marks = 1,
    this.difficulty = 'medium',
    this.status = 'draft',
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  QuestionBankItemModel copyWith({
    String? questionId,
    String? subjectId,
    String? subjectName,
    String? teacherId,
    String? teacherName,
    String? paperId,
    String? question,
    List<String>? options,
    int? correctAnswer,
    String? explanation,
    int? marks,
    String? difficulty,
    String? status,
    String? reviewedBy,
    DateTime? reviewedAt,
    DateTime? createdAt,
  }) {
    return QuestionBankItemModel(
      questionId: questionId ?? this.questionId,
      subjectId: subjectId ?? this.subjectId,
      subjectName: subjectName ?? this.subjectName,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      paperId: paperId ?? this.paperId,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation: explanation ?? this.explanation,
      marks: marks ?? this.marks,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory QuestionBankItemModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    final opts = (map['options'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    return QuestionBankItemModel(
      questionId: docId ?? map['questionId']?.toString() ?? '',
      subjectId: map['subjectId']?.toString() ?? '',
      subjectName: map['subjectName']?.toString() ?? '',
      teacherId: map['teacherId']?.toString() ?? '',
      teacherName: map['teacherName']?.toString() ?? '',
      paperId: map['paperId']?.toString(),
      question: map['question']?.toString() ?? '',
      options: opts,
      correctAnswer: (map['correctAnswer'] as num?)?.toInt() ?? 0,
      explanation: map['explanation']?.toString() ?? '',
      marks: (map['marks'] as num?)?.toInt() ?? 1,
      difficulty: map['difficulty']?.toString() ?? 'medium',
      status: map['status']?.toString() ?? 'draft',
      reviewedBy: map['reviewedBy']?.toString(),
      reviewedAt: _parseNullableTimestamp(map['reviewedAt']),
      createdAt: _parseTimestamp(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      if (paperId != null) 'paperId': paperId,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'marks': marks,
      'difficulty': difficulty,
      'status': status,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class ClassroomMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String text;
  final DateTime sentAt;

  const ClassroomMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.sentAt,
  });

  factory ClassroomMessageModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    return ClassroomMessageModel(
      id: docId ?? map['id']?.toString() ?? '',
      senderId: map['senderId']?.toString() ?? '',
      senderName: map['senderName']?.toString() ?? 'Participant',
      senderRole: map['senderRole']?.toString() ?? 'student',
      text: map['text']?.toString() ?? '',
      sentAt: _parseTimestamp(map['sentAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'text': text,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }
}

class ClassroomParticipantModel {
  final String uid;
  final String name;
  final String role;
  final bool isMuted;
  final bool isCameraOn;
  final bool canSpeak;
  final DateTime joinedAt;

  const ClassroomParticipantModel({
    required this.uid,
    required this.name,
    required this.role,
    this.isMuted = true,
    this.isCameraOn = false,
    this.canSpeak = true,
    required this.joinedAt,
  });

  factory ClassroomParticipantModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    return ClassroomParticipantModel(
      uid: docId ?? map['uid']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Participant',
      role: map['role']?.toString() ?? 'student',
      isMuted: map['isMuted'] as bool? ?? true,
      isCameraOn: map['isCameraOn'] as bool? ?? false,
      canSpeak: map['canSpeak'] as bool? ?? true,
      joinedAt: _parseTimestamp(map['joinedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'role': role,
      'isMuted': isMuted,
      'isCameraOn': isCameraOn,
      'canSpeak': canSpeak,
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }
}
