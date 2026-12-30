import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:placementprep/core/constants/app_colors.dart';
import 'package:placementprep/core/models/app_user_model.dart';
import 'package:placementprep/core/models/portal_models.dart';
import 'package:placementprep/core/widgets/portal_scaffold.dart';
import 'package:placementprep/features/live_classroom/widgets/jitsi_stage.dart';
import 'package:placementprep/features/student/providers/student_portal_provider.dart';
import 'package:placementprep/features/student/screens/student_classes_screen.dart';
import 'package:placementprep/providers/auth_provider.dart';
import 'package:placementprep/providers/user_provider.dart';
import 'package:placementprep/screens/auth/login_screen.dart';
import 'package:placementprep/screens/auth/signup_screen.dart';
import 'package:placementprep/widgets/responsive_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const viewports = <String, Size>{
    'Large Desktop (1920x1080)': Size(1920, 1080),
    'Standard Laptop (1366x768)': Size(1366, 768),
    'Tablet Landscape (1024x768)': Size(1024, 768),
    'Tablet Portrait (768x1024)': Size(768, 1024),
    'Mobile Large (430x932)': Size(430, 932),
    'Mobile Standard (390x844)': Size(390, 844),
    'Mobile Small (360x800)': Size(360, 800),
  };

  final now = DateTime(2026, 12, 23, 14, 0);

  final sampleSubjects = [
    SubjectModel(
      subjectId: 'sub_dsa',
      subjectName: 'Data Structures & Algorithms',
      code: 'CS301',
      description: 'Trees, Graphs, Dynamic Programming & System Complexity',
      teacherIds: ['t_1'],
      studentIds: ['stu_1'],
      isActive: true,
      createdAt: now,
    ),
    SubjectModel(
      subjectId: 'sub_dbms',
      subjectName: 'Database Management Systems',
      code: 'CS302',
      description: 'SQL Optimization, Transactions & Distributed Storage',
      teacherIds: ['t_2'],
      studentIds: ['stu_1'],
      isActive: true,
      createdAt: now,
    ),
  ];

  final sampleClasses = [
    ClassSessionModel(
      classId: 'cls_live',
      subjectId: 'sub_dsa',
      subjectName: 'Data Structures & Algorithms',
      teacherId: 't_1',
      teacherName: 'Dr. Anand Sharma',
      title: 'Live Graph Traversal & Shortest Paths Workshop',
      description: 'Hands-on Dijkstra, BFS, and DFS coding patterns',
      scheduledAt: now,
      duration: 60,
      status: 'live',
      meetingId: 'anhire-class-cls_live',
      studentIds: ['stu_1'],
      maxParticipants: 60,
      activeParticipantsCount: 18,
    ),
    ClassSessionModel(
      classId: 'cls_up',
      subjectId: 'sub_dbms',
      subjectName: 'Database Management Systems',
      teacherId: 't_2',
      teacherName: 'Prof. Meera Iyer',
      title: 'Query Execution Plans & B-Tree Indexing',
      description: 'Understanding Postgres EXPLAIN ANALYZE',
      scheduledAt: now.add(const Duration(days: 1)),
      duration: 45,
      status: 'scheduled',
      meetingId: 'anhire-class-cls_up',
      studentIds: ['stu_1'],
      maxParticipants: 60,
      activeParticipantsCount: 0,
    ),
  ];

  final sampleUser = AppUserModel(
    uid: 'stu_1',
    name: 'Aarav Patel',
    email: 'aarav@example.com',
    role: UserRole.student,
    status: AccountStatus.active,
    createdAt: now,
    updatedAt: now,
  );

  Future<void> pumpAndVerifyNoOverflow(
    WidgetTester tester,
    Size viewport,
    Widget widget,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };

    try {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(widget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    } finally {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      FlutterError.onError = prevOnError;
    }

    final overflowErrors = errors
        .where(
          (e) =>
              e.toString().contains('RenderFlex overflowed') ||
              e.toString().contains('overflowed by'),
        )
        .toList();

    expect(
      errors,
      isEmpty,
      reason:
          'Unexpected Flutter errors at ${viewport.width.toInt()}x${viewport.height.toInt()}: $errors',
    );
    expect(
      overflowErrors,
      isEmpty,
      reason:
          'Found layout overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}: $overflowErrors',
    );
  }

  group('Responsive Viewport Audit Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    for (final entry in viewports.entries) {
      testWidgets(
        'ResponsiveScaffold renders cleanly with zero overflow at ${entry.key}',
        (tester) async {
          final router = GoRouter(
            initialLocation: '/dashboard',
            routes: [
              ShellRoute(
                builder: (context, state, child) =>
                    ResponsiveScaffold(child: child),
                routes: [
                  GoRoute(
                    path: '/dashboard',
                    builder: (context, state) => const Center(
                      child: Text('Dashboard Content'),
                    ),
                  ),
                ],
              ),
            ],
          );

          await pumpAndVerifyNoOverflow(
            tester,
            entry.value,
            MaterialApp.router(routerConfig: router),
          );
        },
      );

      testWidgets(
        'StudentClassesScreen renders live/upcoming classes & subjects cleanly at ${entry.key}',
        (tester) async {
          await pumpAndVerifyNoOverflow(
            tester,
            entry.value,
            ProviderScope(
              overrides: [
                authStateProvider.overrideWith((ref) => Stream.value(null)),
                appUserProvider.overrideWith((ref) => Stream.value(sampleUser)),
                enrolledSubjectsProvider.overrideWithValue(
                  AsyncValue.data(sampleSubjects),
                ),
                studentClassesProvider.overrideWith(
                  (ref) => Stream.value(sampleClasses),
                ),
                studentPublishedQuestionsProvider.overrideWith(
                  (ref) => Stream.value(const []),
                ),
              ],
              child: const MaterialApp(home: StudentClassesScreen()),
            ),
          );

          expect(find.text('My Subjects & Live Classes'), findsOneWidget);
          expect(find.text('Join Live'), findsOneWidget);
        },
      );

      testWidgets(
        'PortalScaffold renders Teacher Portal chrome cleanly at ${entry.key}',
        (tester) async {
          await pumpAndVerifyNoOverflow(
            tester,
            entry.value,
            ProviderScope(
              overrides: [
                authStateProvider.overrideWith((ref) => Stream.value(null)),
                appUserProvider.overrideWith((ref) => Stream.value(sampleUser)),
              ],
              child: MaterialApp(
                home: PortalScaffold(
                  portalTitle: 'TEACHER PORTAL',
                  portalAccent: AppColors.primary,
                  navItems: const [
                    PortalNavItem(
                      label: 'Dashboard',
                      route: '/teacher/dashboard',
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard,
                    ),
                    PortalNavItem(
                      label: 'My Subjects',
                      route: '/teacher/subjects',
                      icon: Icons.book_outlined,
                      activeIcon: Icons.book,
                    ),
                  ],
                  child: const Center(child: Text('Portal Body')),
                ),
              ),
            ),
          );

          expect(find.text('TEACHER PORTAL'), findsWidgets);
        },
      );
    }

    testWidgets(
      'LoginScreen and SignupScreen render cleanly on smallest mobile (360x800)',
      (tester) async {
        await pumpAndVerifyNoOverflow(
          tester,
          const Size(360, 800),
          const ProviderScope(
            child: MaterialApp(home: LoginScreen()),
          ),
        );
        expect(find.text('Welcome back!'), findsOneWidget);

        await pumpAndVerifyNoOverflow(
          tester,
          const Size(360, 800),
          const ProviderScope(
            child: MaterialApp(home: SignupScreen()),
          ),
        );
        expect(find.text('Create your account'), findsOneWidget);
      },
    );

    testWidgets(
      'JitsiClassroomStage renders cleanly on desktop, tablet, and small mobile',
      (tester) async {
        for (final viewport in [
          const Size(1920, 1080),
          const Size(768, 1024),
          const Size(360, 800),
        ]) {
          await pumpAndVerifyNoOverflow(
            tester,
            viewport,
            MaterialApp(
              home: Scaffold(
                body: JitsiClassroomStage(
                  roomName: 'anhire-class-test01',
                  displayName: 'Prof. Anand Sharma',
                  isTeacher: true,
                  isMuted: false,
                  isCameraOn: true,
                  domain: kJitsiServerOptions.first.domain,
                ),
              ),
            ),
          );
          expect(find.textContaining('anhire-class-test01'), findsOneWidget);
        }
      },
    );
  });
}
