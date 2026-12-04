import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/parent_settings_repository_impl.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/parent_settings_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/delete_child_dialog.dart';
import 'package:sahajpath_app/features/student_profile/data/models/student_model.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

import '../support/fake_http.dart';

class _Repo extends Mock implements ParentSettingsRepository {}

class _Students extends Mock implements StudentRepository {}

/// Full Step 8 in the app: account and child deletion with a 7-day cancel window (ACC-07;
/// docs/API_DOCUMENTATION.md, "Full Step 8").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  final students = ListStudents(MockStudentRepository());

  group('deletion repository', () {
    test('profile: deletionRequestedAt gives the due date (+7 days)', () {
      final p = ParentSettingsRepositoryImpl.parseProfile({
        'name': 'Neha',
        'phone': '+919876543210',
        'deletionRequestedAt': '2026-12-04T10:00:00.000Z',
      });
      expect(p.deletionRequestedAt, DateTime.utc(2026, 12, 4, 10).toLocal());
      expect(
        p.deletionDueAt,
        DateTime.utc(2026, 12, 4, 10).toLocal().add(const Duration(days: 7)),
      );
      final none = ParentSettingsRepositoryImpl.parseProfile({
        'name': 'Neha',
        'phone': '+919876543210',
        'deletionRequestedAt': null,
      });
      expect(none.deletionDueAt, isNull);
    });

    test(
      'cancel account deletion sends DELETE and reads { cancelled }',
      () async {
        final adapter = FakeHttpAdapter({
          'DELETE /parents/me/deletion-request': (_) =>
              (status: 200, body: {'cancelled': true}),
        });
        final repo = ParentSettingsRepositoryImpl(client(adapter));
        expect(await repo.cancelAccountDeletion(), isTrue);
        expect(adapter.requests.single.method, 'DELETE');
        expect(adapter.requests.single.path, '/parents/me/deletion-request');
      },
    );

    test(
      'child deletion: POST, kept for the session, DELETE clears it',
      () async {
        final adapter = FakeHttpAdapter({
          'POST /students/s1/deletion-request': (_) => (
            status: 200,
            body: {
              'studentId': 's1',
              'deletionRequestedAt': '2026-12-04T10:00:00.000Z',
              'dueAt': '2026-12-11T10:00:00.000Z',
            },
          ),
          'DELETE /students/s1/deletion-request': (_) => (
            status: 200,
            body: {
              'studentId': 's1',
              'deletionRequestedAt': null,
              'dueAt': null,
            },
          ),
        });
        final repo = ParentSettingsRepositoryImpl(client(adapter));
        final d = await repo.requestChildDeletion('s1');
        expect(d.studentId, 's1');
        expect(d.dueAt, DateTime.utc(2026, 12, 11, 10).toLocal());
        expect(repo.childDeletions().keys, ['s1']);

        await repo.cancelChildDeletion('s1');
        expect(adapter.requests.last.method, 'DELETE');
        expect(adapter.requests.last.path, '/students/s1/deletion-request');
        expect(repo.childDeletions(), {'s1': null}); // cancelled this session
      },
    );

    test('a missing dueAt is computed as request + 7 days', () {
      final d = ParentSettingsRepositoryImpl.parseChildDeletion({
        'deletionRequestedAt': '2026-12-04T10:00:00.000Z',
      }, 's2');
      expect(d!.studentId, 's2');
      expect(d.dueAt.difference(d.requestedAt), const Duration(days: 7));
    });

    test("another family's child: the 404 reaches the caller", () async {
      final adapter = FakeHttpAdapter({
        'POST /students/x/deletion-request': (_) => (
          status: 404,
          body: {'code': 'NOT_FOUND', 'message': 'Child not found.'},
        ),
      });
      final repo = ParentSettingsRepositoryImpl(client(adapter));
      await expectLater(
        repo.requestChildDeletion('x'),
        throwsA(isA<Failure>().having((f) => f.statusCode, 'status', 404)),
      );
      expect(repo.childDeletions(), isEmpty);
    });
  });

  group('cancel flows (demo repository)', () {
    test('account: request shows the date, cancel clears it', () async {
      final repo = MockParentSettingsRepository();
      final cubit = ParentSettingsCubit(repo, students);
      await cubit.load();
      expect(cubit.state.data!.settings.profile.deletionDueAt, isNull);

      await repo.deleteAccount();
      await cubit.refresh();
      final profile = cubit.state.data!.settings.profile;
      expect(
        profile.deletionDueAt!.difference(profile.deletionRequestedAt!),
        const Duration(days: 7),
      );

      expect(await cubit.cancelAccountDeletion(), isNull);
      expect(cubit.state.data!.settings.profile.deletionRequestedAt, isNull);
      expect((await repo.settings()).profile.deletionRequestedAt, isNull);
    });

    test(
      'child: request on the profile, shown and cancelled in Settings',
      () async {
        final repo = MockParentSettingsRepository();
        final child = ChildProfileCubit(repo, students, 'stu_anya');
        await child.load();
        expect(child.state.data!.deletion, isNull);
        expect(await child.requestDeletion(), isNull);
        expect(child.state.data!.deletion!.studentId, 'stu_anya');

        final settings = ParentSettingsCubit(repo, students);
        await settings.load();
        expect(settings.state.data!.childDeletions.keys, ['stu_anya']);
        expect(await settings.cancelChildDeletion('stu_anya'), isNull);
        expect(settings.state.data!.childDeletions, isEmpty);

        await child.load();
        expect(child.state.data!.deletion, isNull);
      },
    );

    test(
      'a failed cancel keeps the pending state and returns the failure',
      () async {
        final repo = _Repo();
        final pending = DateTime(2026, 12, 4);
        when(repo.settings).thenAnswer(
          (_) async => ParentSettings(
            profile: ParentProfile(
              name: 'Neha',
              phone: '+919876543210',
              deletionRequestedAt: pending,
            ),
            preferences: const ParentPreferences(
              reports: ReportPreferences.defaults,
              children: [],
            ),
          ),
        );
        when(repo.childDeletions).thenReturn(const {});
        when(repo.cancelAccountDeletion)
            .thenThrow(const Failure.unknown('down'));
        final cubit = ParentSettingsCubit(repo, students);
        await cubit.load();
        expect(await cubit.cancelAccountDeletion(), isA<Failure>());
        expect(cubit.state.data!.settings.profile.deletionRequestedAt, pending);
      },
    );

    test('the child dialog needs the exact name', () {
      expect(DeleteChildDialog.matches('anya ', 'Anya'), isTrue);
      expect(DeleteChildDialog.matches('Any', 'Anya'), isFalse);
      expect(DeleteChildDialog.matches('', ''), isFalse);
    });
  });

  group('child deletion from GET /students', () {
    final json = {
      'id': 's1',
      'name': 'Aarav',
      'board': 'CBSE',
      'grade': 6,
      'language': 'en',
      'deletionRequestedAt': '2026-12-04T10:00:00.000Z',
    };

    test('StudentModel parses deletionRequestedAt (null when absent)', () {
      final s = StudentModel.fromJson(json);
      expect(s.deletionRequestedAt, DateTime.utc(2026, 12, 4, 10).toLocal());
      expect(
        StudentModel.fromJson({...json, 'deletionRequestedAt': null})
            .deletionRequestedAt,
        isNull,
      );
      expect(
        StudentModel.fromJson(StudentModel.toJson(s)).deletionRequestedAt,
        s.deletionRequestedAt,
      );
    });

    test('server date + 7 days; this session’s change wins', () {
      final s = StudentModel.fromJson(json);
      final fromServer = effectiveChildDeletion(s, const {})!;
      expect(fromServer.dueAt, DateTime.utc(2026, 12, 11, 10).toLocal());
      expect(effectiveChildDeletion(s, const {'s1': null}), isNull);
      final requested = ChildDeletion(
        studentId: 's1',
        requestedAt: DateTime(2026, 12, 5),
        dueAt: DateTime(2026, 12, 12),
      );
      expect(effectiveChildDeletion(s, {'s1': requested}), requested);
      expect(
        effectiveChildDeletion(
          StudentModel.fromJson({...json, 'deletionRequestedAt': null}),
          const {},
        ),
        isNull,
      );
    });

    test('Settings and child profile show the server state', () async {
      final studentRepo = _Students();
      when(studentRepo.list)
          .thenAnswer((_) async => [StudentModel.fromJson(json)]);
      final list = ListStudents(studentRepo);
      final repo = MockParentSettingsRepository();
      final settings = ParentSettingsCubit(repo, list);
      await settings.load();
      expect(
        settings.state.data!.childDeletions['s1']!.dueAt,
        DateTime.utc(2026, 12, 11, 10).toLocal(),
      );
      final child = ChildProfileCubit(repo, list, 's1');
      await child.load();
      expect(child.state.data!.deletion, isNotNull);
      expect(await settings.cancelChildDeletion('s1'), isNull);
      expect(settings.state.data!.childDeletions, isEmpty);
    });
  });

  group('notification route', () {
    test('DELETION_SCHEDULED (/parent/settings) opens the Settings tab', () {
      expect(notificationTarget('/parent/settings'), (
        location: Routes.parentSettings,
        push: false,
      ));
      expect(
        NotificationStrings.actionFor('/parent/settings'),
        NotificationStrings.open,
      );
    });
  });

  testWidgets('Settings: banner, confirm, cancel', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = MockParentSettingsRepository();
    await tester.runAsync(repo.deleteAccount);
    final cubit = ParentSettingsCubit(repo, students);
    await tester.pumpWidget(
      BlocProvider<ParentSettingsCubit>(
        create: (_) => cubit..load(),
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const ParentSettingsPage()),
            ],
          ),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final due = cubit.state.data!.settings.profile.deletionDueAt!;
    expect(
      find.text(ParentSettingsStrings.accountDeletionBanner(due)),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('cancel-deletion')));
    await tester.pumpAndSettle();
    expect(
      find.text(ParentSettingsStrings.cancelDeletionTitle),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('confirm-cancel-deletion')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-deletion-banner')), findsNothing);
    expect(find.text(ParentSettingsStrings.deletionCancelled), findsOneWidget);
  });
}
