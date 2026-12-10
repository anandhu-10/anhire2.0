import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../providers/auth_provider.dart';

final allSubjectsProvider = StreamProvider<List<SubjectModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamSubjects();
});

final studentEnrollmentsProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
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

final allClassesStreamProvider = StreamProvider<List<ClassSessionModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllClasses();
});

final studentClassesProvider =
    Provider<AsyncValue<List<ClassSessionModel>>>((ref) {
  final enrollmentsAsync = ref.watch(studentEnrollmentsProvider);
  final classesAsync = ref.watch(allClassesStreamProvider);

  if (enrollmentsAsync.isLoading || classesAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (enrollmentsAsync.hasError) {
    return AsyncValue.error(
      enrollmentsAsync.error!,
      enrollmentsAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (classesAsync.hasError) {
    return AsyncValue.error(
      classesAsync.error!,
      classesAsync.stackTrace ?? StackTrace.current,
    );
  }

  final enrolledIds =
      (enrollmentsAsync.value ?? []).map((e) => e.subjectId).toSet();
  final filtered = (classesAsync.value ?? [])
      .where((c) => enrolledIds.contains(c.subjectId))
      .toList();
  return AsyncValue.data(filtered);
});

final studentAttendanceProvider = StreamProvider<List<AttendanceModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref.watch(portalRepositoryProvider).streamStudentAttendance(user.uid);
});

final studentPublishedQuestionsProvider =
    StreamProvider<List<QuestionBankItemModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamPublishedQuestionBank();
});
