import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/user_provider.dart';

final allSubjectsProvider = StreamProvider<List<SubjectModel>>((ref) {
  final appUser = ref.watch(appUserProvider).value;
  if (appUser == null || !appUser.isStudentActive) {
    return Stream.value([]);
  }
  return ref.watch(portalRepositoryProvider).streamSubjects();
});

final studentEnrollmentsProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  final appUser = ref.watch(appUserProvider).value;
  if (user == null || appUser == null || !appUser.isStudentActive) {
    return Stream.value([]);
  }
  return ref.watch(portalRepositoryProvider).streamStudentEnrollments(user.uid);
});

final enrolledSubjectsProvider = Provider<AsyncValue<List<SubjectModel>>>((ref) {
  final enrollmentsAsync = ref.watch(studentEnrollmentsProvider);
  final subjectsAsync = ref.watch(allSubjectsProvider);

  if (enrollmentsAsync.isLoading || subjectsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (enrollmentsAsync.hasError) {
    return AsyncValue.error(
      enrollmentsAsync.error!,
      enrollmentsAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (subjectsAsync.hasError) {
    return AsyncValue.error(
      subjectsAsync.error!,
      subjectsAsync.stackTrace ?? StackTrace.current,
    );
  }

  final enrolledIds =
      (enrollmentsAsync.value ?? []).map((e) => e.subjectId).toSet();
  final subjects = (subjectsAsync.value ?? [])
      .where((s) => s.isActive && enrolledIds.contains(s.subjectId))
      .toList();
  return AsyncValue.data(subjects);
});

final studentClassesProvider = StreamProvider<List<ClassSessionModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  final appUserAsync = ref.watch(appUserProvider);
  final enrollmentsAsync = ref.watch(studentEnrollmentsProvider);

  if (user == null) {
    return Stream.value([]);
  }

  final appUser = appUserAsync.value;
  if (appUser == null || !appUser.isStudentActive) {
    return Stream.value([]);
  }

  final subjectIds = (enrollmentsAsync.value ?? [])
      .map((e) => e.subjectId)
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  return ref.watch(portalRepositoryProvider).streamStudentClasses(
        studentId: user.uid,
        enrolledSubjectIds: subjectIds,
      );
});

final studentAttendanceProvider = StreamProvider<List<AttendanceModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  final appUser = ref.watch(appUserProvider).value;
  if (user == null || appUser == null || !appUser.isStudentActive) {
    return Stream.value([]);
  }
  return ref.watch(portalRepositoryProvider).streamStudentAttendance(user.uid);
});

final studentPublishedQuestionsProvider =
    StreamProvider<List<QuestionBankItemModel>>((ref) {
  final appUser = ref.watch(appUserProvider).value;
  if (appUser == null || !appUser.isStudentActive) {
    return Stream.value([]);
  }
  return ref.watch(portalRepositoryProvider).streamPublishedQuestionBank();
});
