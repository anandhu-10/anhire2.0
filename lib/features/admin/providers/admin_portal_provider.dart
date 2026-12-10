import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../models/aptitude_problem_model.dart';
import '../../../models/coding_problem_model.dart';
import '../../../providers/aptitude_provider.dart';
import '../../../providers/coding_provider.dart';

final adminAllUsersProvider = StreamProvider<List<AppUserModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllUsers();
});

final adminTeacherRequestsProvider =
    StreamProvider<List<TeacherRequestModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamTeacherRequests();
});

final adminSubjectsProvider = StreamProvider<List<SubjectModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamSubjects();
});

final adminEnrollmentsProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllEnrollments();
});

final adminClassesProvider = StreamProvider<List<ClassSessionModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllClasses();
});

final adminAttendanceProvider = StreamProvider<List<AttendanceModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllAttendance();
});

final adminQuestionPapersProvider =
    StreamProvider<List<QuestionPaperModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllQuestionPapers();
});

final adminQuestionBankProvider =
    StreamProvider<List<QuestionBankItemModel>>((ref) {
  return ref.watch(portalRepositoryProvider).streamAllQuestionBank();
});

final adminAptitudeProblemsProvider =
    Provider<AsyncValue<List<AptitudeProblemModel>>>((ref) {
  return ref.watch(aptitudeQuestionsProvider);
});

final adminCodingProblemsProvider =
    Provider<AsyncValue<List<CodingProblemModel>>>((ref) {
  return ref.watch(codingProblemsProvider);
});
