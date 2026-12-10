import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../models/profile_model.dart';
import '../../../providers/auth_provider.dart';

final teacherAllSubjectsProvider = StreamProvider<List<SubjectModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamSubjects();
});

final teacherAssignedSubjectsProvider =
    Provider<AsyncValue<List<SubjectModel>>>((ref) {
  final user = ref.watch(authStateProvider).value;
  final subjectsAsync = ref.watch(teacherAllSubjectsProvider);
  if (user == null) return const AsyncValue.data([]);
  return subjectsAsync.whenData(
    (list) => list
        .where((s) => s.isActive && s.teacherIds.contains(user.uid))
        .toList(),
  );
});

final teacherAllEnrollmentsProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllEnrollments();
});

final teacherAuthorizedEnrollmentsProvider =
    Provider<AsyncValue<List<EnrollmentModel>>>((ref) {
  final subjectsAsync = ref.watch(teacherAssignedSubjectsProvider);
  final enrollmentsAsync = ref.watch(teacherAllEnrollmentsProvider);

  if (subjectsAsync.isLoading || enrollmentsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (subjectsAsync.hasError) {
    return AsyncValue.error(
      subjectsAsync.error!,
      subjectsAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (enrollmentsAsync.hasError) {
    return AsyncValue.error(
      enrollmentsAsync.error!,
      enrollmentsAsync.stackTrace ?? StackTrace.current,
    );
  }

  final subjectIds =
      (subjectsAsync.value ?? []).map((s) => s.subjectId).toSet();
  final authorized = (enrollmentsAsync.value ?? [])
      .where((e) => e.status == 'active' && subjectIds.contains(e.subjectId))
      .toList();
  return AsyncValue.data(authorized);
});

final teacherAllStudentUsersProvider = StreamProvider<List<AppUserModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamStudents();
});

final teacherAllStudentProfilesProvider =
    StreamProvider<List<ProfileModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllStudentProfiles();
});

final teacherAuthorizedStudentsProvider =
    Provider<AsyncValue<List<AppUserModel>>>((ref) {
  final enrollAsync = ref.watch(teacherAuthorizedEnrollmentsProvider);
  final studentsAsync = ref.watch(teacherAllStudentUsersProvider);

  if (enrollAsync.isLoading || studentsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (enrollAsync.hasError) {
    return AsyncValue.error(
      enrollAsync.error!,
      enrollAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (studentsAsync.hasError) {
    return AsyncValue.error(
      studentsAsync.error!,
      studentsAsync.stackTrace ?? StackTrace.current,
    );
  }

  final studentIds =
      (enrollAsync.value ?? []).map((e) => e.studentId).toSet();
  final filtered = (studentsAsync.value ?? [])
      .where((u) => studentIds.contains(u.uid))
      .toList();
  return AsyncValue.data(filtered);
});

final teacherClassesProvider = StreamProvider<List<ClassSessionModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref.watch(portalRepositoryProvider).streamTeacherClasses(user.uid);
});

final teacherAttendanceProvider = StreamProvider<List<AttendanceModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref.watch(portalRepositoryProvider).streamTeacherAttendance(user.uid);
});

final teacherQuestionPapersProvider =
    StreamProvider<List<QuestionPaperModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref
      .watch(portalRepositoryProvider)
      .streamTeacherQuestionPapers(user.uid);
});

final teacherQuestionBankProvider =
    StreamProvider<List<QuestionBankItemModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref
      .watch(portalRepositoryProvider)
      .streamTeacherQuestionBank(user.uid);
});

final teacherPublishedQuestionsProvider =
    StreamProvider<List<QuestionBankItemModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamPublishedQuestionBank();
});
