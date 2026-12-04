import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

class _MockSettingsRepo extends Mock implements ParentSettingsRepository {}

class _MockStudentRepo extends Mock implements StudentRepository {}

void main() {
  late MockParentSettingsRepository repo;
  late MockStudentRepository studentRepo;
  late ListStudents students;

  setUp(() {
    repo = MockParentSettingsRepository();
    studentRepo = MockStudentRepository();
    students = ListStudents(studentRepo);
  });

  group('ParentSettingsCubit', () {
    test('loads settings with the parent’s children', () async {
      final cubit = ParentSettingsCubit(repo, students);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.settings.profile.name, 'Neha Sharma');
      expect(cubit.state.data!.children.map((c) => c.name), ['Aarav', 'Anya']);
    });

    test('saving report preferences stores them', () async {
      final cubit = ParentSettingsCubit(repo, students);
      await cubit.load();
      final failure = await cubit.savePreferences(
        const PreferencesUpdate(
          pushEnabled: false,
          reportHour: 20,
          reportMinute: 15,
          weeklyDay: 6,
        ),
      );
      expect(failure, isNull);
      final reports = cubit.state.data!.settings.reports;
      expect(reports.pushEnabled, isFalse);
      expect((reports.reportHour, reports.reportMinute), (20, 15));
      expect(reports.weeklyDay, 6);
      expect((await repo.settings()).reports.pushEnabled, isFalse);
    });

    test(
      'a child schedule saves the goal; days without a time clear it',
      () async {
        final cubit = ParentSettingsCubit(repo, students);
        await cubit.load();
        expect(
          await cubit.savePreferences(
            const PreferencesUpdate(
              children: [
                ChildScheduleUpdate(
                  studentId: 'stu_anya',
                  dailyGoalMinutes: 45,
                  studyDays: [6, 7],
                  studyHour: 10,
                  studyMinute: 0,
                ),
              ],
            ),
          ),
          isNull,
        );
        var anya = cubit.state.data!.settings.schedules.last;
        expect(anya.dailyGoalMinutes, 45);
        expect(anya.studyDays, [6, 7]);
        expect(
          ParentSettingsStrings.scheduleLine(anya),
          'Goal 45 min · Sat, Sun at 10:00 AM',
        );
        await cubit.savePreferences(
          const PreferencesUpdate(
            children: [
              ChildScheduleUpdate(
                studentId: 'stu_anya',
                studyDays: [],
                clearStudyTime: true,
              ),
            ],
          ),
        );
        anya = cubit.state.data!.settings.schedules.last;
        expect(anya.studyDays, isEmpty);
        expect(anya.hasTime, isFalse);
      },
    );

    test(
      'a rejected save reverts and returns the validation failure',
      () async {
        final cubit = ParentSettingsCubit(repo, students);
        await cubit.load();
        final before = cubit.state.data;
        final failure = await cubit.savePreferences(
          const PreferencesUpdate(
            children: [
              ChildScheduleUpdate(
                studentId: 'stu_aarav',
                dailyGoalMinutes: 999,
              ),
            ],
          ),
        );
        expect(failure?.statusCode, 400);
        expect(cubit.state.data, before);
        expect(
          preferencesFailureMessage(failure!),
          'Please check the values and try again.',
        );
        final other = await cubit.savePreferences(
          const PreferencesUpdate(
            children: [ChildScheduleUpdate(studentId: 'stu_other_family')],
          ),
        );
        expect(other?.statusCode, 404);
        expect(
          preferencesFailureMessage(const Failure.network()),
          ParentSettingsStrings.saveFailed,
        );
      },
    );

    test('a failed toggle reverts and returns the failure', () async {
      final failing = _MockSettingsRepo();
      final real = await repo.settings();
      when(failing.settings).thenAnswer((_) async => real);
      when(failing.childDeletions).thenReturn(const {});
      when(
        () => failing.updatePreferences(
          const PreferencesUpdate(inAppEnabled: false),
        ),
      ).thenThrow(const Failure.network());
      final cubit = ParentSettingsCubit(failing, students);
      await cubit.load();
      final failure = await cubit.savePreferences(
        const PreferencesUpdate(inAppEnabled: false),
      );
      expect(failure, const Failure.network());
      expect(cubit.state.data!.settings.reports.inAppEnabled, isTrue);
    });
  });

  group('PrivacyCubit', () {
    test('keep-chats toggle and consent withdrawal', () async {
      final cubit = PrivacyCubit(repo, students);
      await cubit.load();
      expect(cubit.state.data!.childNames, ['Aarav', 'Anya']);
      expect(cubit.state.data!.privacy.consent.active, isTrue);

      await cubit.setKeepTutorChats(false);
      expect(cubit.state.data!.privacy.keepTutorChats, isFalse);

      expect(await cubit.withdrawConsent(), isNull);
      expect(cubit.state.data!.privacy.consent.active, isFalse);
    });
  });

  group('ChildProfileCubit', () {
    test('loads one of the parent’s children', () async {
      final cubit = ChildProfileCubit(repo, students, DemoStudents.aarav.id);
      await cubit.load();
      expect(cubit.state.data!.student.name, 'Aarav');
      expect(cubit.state.data!.details.fullName, 'Aarav Sharma');
    });

    test('an id outside the family is not found', () async {
      final cubit = ChildProfileCubit(repo, students, 'stu_other_family');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure!.code, 'NOT_FOUND');
    });
  });

  group('DeleteAccountCubit', () {
    blocTest<DeleteAccountCubit, DeleteAccountState>(
      'is disabled until DELETE is typed exactly',
      build: () => DeleteAccountCubit(repo, students),
      act: (cubit) async {
        cubit.setConfirmText('delete');
        expect(cubit.state.canDelete, isFalse);
        await cubit.delete();
        cubit.setConfirmText('DELET');
        expect(cubit.state.canDelete, isFalse);
        cubit.setConfirmText(' DELETE ');
        expect(cubit.state.canDelete, isTrue);
      },
      verify: (_) => expect(repo.deletionRequested, isFalse),
    );

    blocTest<DeleteAccountCubit, DeleteAccountState>(
      'deletes after confirmation',
      build: () => DeleteAccountCubit(repo, students),
      act: (cubit) async {
        cubit.setConfirmText('DELETE');
        await cubit.delete();
      },
      skip: 1,
      expect: () => [
        const DeleteAccountState(confirmText: 'DELETE', busy: true),
        const DeleteAccountState(confirmText: 'DELETE', deleted: true),
      ],
      verify: (_) => expect(repo.deletionRequested, isTrue),
    );

    test('loads household names for the warning', () async {
      final cubit = DeleteAccountCubit(repo, students);
      await cubit.load();
      expect(cubit.state.names, ['Neha', 'Aarav', 'Anya']);
      expect(
        ParentSettingsStrings.deleteBody(cubit.state.names),
        'This removes everything for Neha, Aarav and Anya. It can’t be undone.',
      );
    });
  });

  group('ResetPinCubit', () {
    test('sets the PIN when both entries match', () async {
      final mockRepo = _MockStudentRepo();
      when(() => mockRepo.setPin(any(), any())).thenAnswer((_) async {});
      final cubit = ResetPinCubit(SetStudentPin(mockRepo), 'stu_aarav');
      for (final d in '2468'.split('')) {
        cubit.addDigit(d);
      }
      expect(cubit.state.stage, PinStage.confirm);
      for (final d in '2468'.split('')) {
        cubit.addDigit(d);
      }
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.done, isTrue);
      verify(() => mockRepo.setPin('stu_aarav', '2468')).called(1);
    });

    test('a mismatch clears the confirmation', () {
      final cubit = ResetPinCubit(SetStudentPin(studentRepo), 'stu_aarav');
      for (final d in '24681357'.split('')) {
        cubit.addDigit(d);
      }
      expect(cubit.state.stage, PinStage.confirm);
      expect(cubit.state.mismatch, isTrue);
      expect(cubit.state.current, isEmpty);
      expect(cubit.state.done, isFalse);
    });
  });

  test('names are joined naturally', () {
    expect(ParentSettingsStrings.joinNames(['Aarav']), 'Aarav');
    expect(
      ParentSettingsStrings.joinNames(['Aarav', 'Anya']),
      'Aarav and Anya',
    );
  });
}
