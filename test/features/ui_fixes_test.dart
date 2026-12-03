import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/mock_child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/child_setup_page.dart';
import 'package:sahajpath_app/features/learn/data/repositories/mock_learn_repository.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/learn_strings.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/learn_page.dart';
import 'package:sahajpath_app/features/student_profile/data/models/student_model.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/student_repository_impl.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/edit_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/pages/edit_student_page.dart';
import 'package:dio/dio.dart';

import '../support/fake_http.dart';

/// Two boards with different classes, so filtering is visible.
const _options = SetupOptions(
  boards: [
    SetupBoard(
      code: 'CBSE',
      name: 'CBSE',
      grades: [
        SetupGrade(number: 1, name: 'Class 1', subjects: []),
        SetupGrade(number: 2, name: 'Class 2', subjects: []),
      ],
    ),
    SetupBoard(
      code: 'ICSE',
      name: 'ICSE',
      grades: [
        SetupGrade(number: 7, name: 'Class 7', subjects: []),
        SetupGrade(number: 8, name: 'Class 8', subjects: []),
      ],
    ),
  ],
  languages: [
    SetupLanguage(code: 'en', name: 'English'),
    SetupLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी'),
  ],
  interests: [
    SetupInterest(label: 'Cricket'),
    SetupInterest(label: 'Space'),
    SetupInterest(label: 'Music'),
  ],
);

class _FixedOptions implements SetupOptionsRepository {
  @override
  Future<SetupOptions> get() async => _options;
}

class _EmptyLearn extends MockLearnRepository {
  @override
  Future<LearnOverview> overview(String studentId) async => const LearnOverview(
    grade: 6,
    board: 'CBSE',
    medium: 'English',
    subjects: [],
    recentlyWatched: [],
  );
}

class _BrokenLearn extends MockLearnRepository {
  @override
  Future<LearnOverview> overview(String studentId) async =>
      throw const Failure(code: 'SERVER', message: 'Server is unavailable.');
}

Widget _app(Widget page, List<BlocProvider> providers) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(path: '/:rest(.*)', builder: (_, _) => const SizedBox()),
    ],
  );
  return MultiBlocProvider(
    providers: providers,
    child: MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

Future<void> _phone(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1080, 2340)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('Add child: board before class', () {
    testWidgets('board step comes second; classes follow the chosen board', (
      tester,
    ) async {
      await _phone(tester);
      final setup =
          ChildSetupCubit(
              createStudent: CreateStudent(MockStudentRepository()),
              savePreferences: SaveLearningPreferences(
                MockChildPreferencesRepository(),
              ),
            )
            ..setName('Riya')
            ..setGender(Gender.female);
      final options = SetupOptionsCubit(_FixedOptions());
      await options.load();
      await tester.pumpWidget(
        _app(const ChildSetupPage(), [
          BlocProvider<ChildSetupCubit>.value(value: setup),
          BlocProvider<SetupOptionsCubit>.value(value: options),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(setup.state.step, SetupStep.board);
      expect(find.text('Step 2 of 6'), findsOneWidget);
      expect(find.byKey(const ValueKey('board-CBSE')), findsOneWidget);
      expect(find.byKey(const ValueKey('grade-1')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('board-ICSE')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(setup.state.step, SetupStep.grade);
      expect(find.byKey(const ValueKey('grade-7')), findsOneWidget);
      expect(find.byKey(const ValueKey('grade-8')), findsOneWidget);
      expect(find.byKey(const ValueKey('grade-1')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('grade-7')));
      await tester.pumpAndSettle();
      expect(setup.state.grade, 7);

      // Back to the board step and switch board: the class is cleared.
      setup.back();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('board-CBSE')));
      await tester.pumpAndSettle();
      expect(setup.state.grade, isNull);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('grade-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('grade-7')), findsNothing);
    });

    test('gradesFor lists only the board’s classes', () {
      expect(_options.gradesFor('ICSE').map((g) => g.number), [7, 8]);
      expect(_options.gradesFor(null), isEmpty);
    });
  });

  group('Learn tab states', () {
    testWidgets('nothing published shows a friendly empty state', (
      tester,
    ) async {
      await _phone(tester);
      final cubit = LearnCubit(_EmptyLearn(), 'stu_aarav');
      await cubit.load();
      await tester.pumpWidget(
        _app(const LearnPage(), [BlocProvider<LearnCubit>.value(value: cubit)]),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('learn-empty')), findsOneWidget);
      expect(find.text(LearnStrings.emptyTitle), findsOneWidget);
      expect(find.text(LearnStrings.emptyBody(6)), findsOneWidget);
      expect(find.text(LearnStrings.refresh), findsOneWidget);
      expect(find.text(LearnStrings.learn), findsOneWidget);
    });

    testWidgets('an error shows a retry that reloads', (tester) async {
      await _phone(tester);
      final cubit = LearnCubit(_BrokenLearn(), 'stu_aarav');
      await cubit.load();
      await tester.pumpWidget(
        _app(const LearnPage(), [BlocProvider<LearnCubit>.value(value: cubit)]),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('learn-error')), findsOneWidget);
      expect(find.text(LearnStrings.loadErrorTitle), findsOneWidget);
      expect(find.text('Server is unavailable.'), findsOneWidget);
      await tester.tap(find.text(LearnStrings.tryAgain));
      await tester.pump();
      expect(cubit.state.status, isNot(LearnStatus.success));
    });
  });

  group('Edit student profile', () {
    Future<
      ({
        EditStudentCubit cubit,
        MockStudentRepository repo,
        ActiveStudentCubit active,
      })
    >
    pumpEdit(WidgetTester tester) async {
      await _phone(tester);
      final repo = MockStudentRepository(
        seed: const [
          Student(
            id: 'stu_1',
            name: 'Riya',
            board: 'CBSE',
            grade: 2,
            language: 'en',
            interests: ['Cricket'],
            hasPin: true,
          ),
        ],
      );
      final auth = MockAuthRepository(repo);
      final session = SessionCubit(
        restoreSession: RestoreSession(auth),
        signOut: SignOut(auth),
      );
      final active = ActiveStudentCubit(session);
      final students = [repo.byId('stu_1')!];
      active.select(students.first);
      final cubit = EditStudentCubit(
        loadStudent: () async => students.first,
        updateStudent: UpdateStudent(repo),
        activeStudent: active,
      );
      final options = SetupOptionsCubit(_FixedOptions());
      await tester.runAsync(() async {
        await cubit.load();
        await options.load();
      });
      await tester.pumpWidget(
        _app(const EditStudentPage(), [
          BlocProvider<EditStudentCubit>.value(value: cubit),
          BlocProvider<SetupOptionsCubit>.value(value: options),
        ]),
      );
      await tester.pumpAndSettle();
      return (cubit: cubit, repo: repo, active: active);
    }

    testWidgets('form shows the profile; board change resets the class', (
      tester,
    ) async {
      final (:cubit, :repo, :active) = await pumpEdit(tester);
      expect(find.widgetWithText(TextField, 'Riya'), findsOneWidget);
      expect(find.byKey(const ValueKey('edit-grade-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('edit-grade-7')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('edit-board-ICSE')));
      await tester.pumpAndSettle();
      expect(cubit.state.grade, isNull);
      expect(cubit.state.canSave, isFalse, reason: 'class is required');
      expect(find.byKey(const ValueKey('edit-grade-7')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('edit-grade-7')));
      await tester.pumpAndSettle();
      expect(cubit.state.canSave, isTrue);
    });

    testWidgets('save sends only the changes and refreshes the active child', (
      tester,
    ) async {
      final (:cubit, :repo, :active) = await pumpEdit(tester);
      await tester.enterText(
        find.byKey(const ValueKey('edit-student-name')),
        'Riya Rao',
      );
      await tester.enterText(
        find.byKey(const ValueKey('edit-student-school')),
        'Green Valley School',
      );
      await tester.tap(find.byKey(const ValueKey('edit-board-ICSE')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('edit-grade-8')));
      await tester.pumpAndSettle();

      final changes = cubit.state.changes;
      expect(changes.name, 'Riya Rao');
      expect(changes.board, 'ICSE');
      expect(changes.grade, 8);
      expect(changes.school, 'Green Valley School');
      expect(changes.language, isNull);
      expect(changes.interests, isNull);

      await tester.runAsync(cubit.save);
      await tester.pumpAndSettle();
      expect(cubit.state.status, EditStudentStatus.saved);
      final saved = repo.byId('stu_1')!;
      expect(saved.name, 'Riya Rao');
      expect(saved.board, 'ICSE');
      expect(saved.grade, 8);
      expect(saved.school, 'Green Valley School');
      expect(active.state, saved);
    });

    testWidgets('a too-short name is rejected in place', (tester) async {
      final (:cubit, :repo, :active) = await pumpEdit(tester);
      await tester.enterText(
        find.byKey(const ValueKey('edit-student-name')),
        'R',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('edit-student-save')));
      await tester.pump();
      expect(cubit.state.nameInvalid, isTrue);
      expect(repo.byId('stu_1')!.name, 'Riya');
    });
  });

  group('StudentRepositoryImpl.updateStudent', () {
    test('PATCHes only the changed fields and maps the response', () async {
      Map<String, dynamic>? sent;
      final adapter = FakeHttpAdapter({
        'PATCH /students/stu_1': (options) {
          sent = Map<String, dynamic>.from(options.data as Map);
          return (
            status: 200,
            body: {
              'id': 'stu_1',
              'name': 'Riya Rao',
              'board': 'ICSE',
              'grade': 8,
              'language': 'en',
              'interests': ['Cricket'],
              'school': 'Green Valley School',
              'hasPin': true,
            },
          );
        },
      });
      final api = ApiClient(
        baseUrl: 'http://test/api/v1',
        dio: Dio()..httpClientAdapter = adapter,
        readToken: () async => 'tok',
        onUnauthorized: () {},
      );
      final repo = StudentRepositoryImpl(api);
      final updated = await repo.updateStudent(
        'stu_1',
        const StudentUpdate(name: 'Riya Rao', board: 'ICSE', grade: 8),
      );
      expect(sent, {'name': 'Riya Rao', 'board': 'ICSE', 'grade': 8});
      expect(updated.school, 'Green Valley School');
      expect(updated.grade, 8);
    });

    test('update body omits untouched fields', () {
      expect(StudentModel.updateToJson(const StudentUpdate(school: '')), {
        'school': '',
      });
    });
  });
}
