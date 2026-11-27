import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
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

    test('toggling the daily report saves it', () async {
      final cubit = ParentSettingsCubit(repo, students);
      await cubit.load();
      final failure = await cubit.setDailyReport(false);
      expect(failure, isNull);
      expect(cubit.state.data!.settings.reports.dailyEnabled, isFalse);
      expect((await repo.settings()).reports.dailyEnabled, isFalse);
    });

    test('a failed toggle reverts and returns the failure', () async {
      final failing = _MockSettingsRepo();
      final real = await repo.settings();
      when(failing.settings).thenAnswer((_) async => real);
      when(() => failing.setWeeklyReport(enabled: any(named: 'enabled')))
          .thenThrow(const Failure.network());
      final cubit = ParentSettingsCubit(failing, students);
      await cubit.load();
      final failure = await cubit.setWeeklyReport(false);
      expect(failure, const Failure.network());
      expect(cubit.state.data!.settings.reports.weeklyEnabled, isTrue);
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
