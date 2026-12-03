import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/mock_child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/set_pin_cubit.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

/// Records the consent version passed on creation.
class _RecordingStudents extends MockStudentRepository {
  _RecordingStudents() : super(seed: const []);
  String? consentVersion;
  NewStudent? lastCreated;

  @override
  Future<Student> createWithConsent(
    NewStudent student, {
    required String consentVersion,
  }) {
    this.consentVersion = consentVersion;
    lastCreated = student;
    return super.createWithConsent(student, consentVersion: consentVersion);
  }
}

class _FailingPinRepo extends MockStudentRepository {
  @override
  Future<void> setPin(String studentId, String pin) async =>
      throw const Failure.network();
}

void main() {
  group('ChildSetupCubit', () {
    late _RecordingStudents students;
    late MockChildPreferencesRepository prefs;

    ChildSetupCubit build() => ChildSetupCubit(
      createStudent: CreateStudent(students),
      savePreferences: SaveLearningPreferences(prefs),
    );

    setUp(() {
      students = _RecordingStudents();
      prefs = MockChildPreferencesRepository();
    });

    test(
      'step 1 needs a gender choice (prefer not to say counts) and sends it',
      () async {
        final cubit = build()..setName('Riya');
        expect(cubit.state.canContinue, isFalse);
        await cubit.next();
        expect(cubit.state.step, SetupStep.name);
        cubit.setGender(Gender.other);
        expect(cubit.state.canContinue, isTrue);
        await cubit.next();
        expect(cubit.state.step, SetupStep.board);
      },
    );

    test('rejects a one-letter name and stays on step 1', () async {
      final cubit = build()..setName('A');
      await cubit.next();
      expect(cubit.state.step, SetupStep.name);
      expect(cubit.state.nameInvalid, isTrue);
    });

    test('each step needs its answer before continuing', () async {
      final cubit = build()
        ..setName('Riya')
        ..setGender(Gender.female);
      await cubit.next();
      expect(cubit.state.step, SetupStep.board, reason: 'board before class');
      expect(cubit.state.canContinue, isFalse);
      await cubit.next();
      expect(cubit.state.step, SetupStep.board);
      cubit.setBoard('ICSE');
      await cubit.next();
      expect(cubit.state.step, SetupStep.grade);
      expect(cubit.state.canContinue, isFalse);
      cubit.setGrade(7);
      await cubit.next();
      expect(cubit.state.step, SetupStep.interests);
      cubit
        ..toggleInterest('Cricket')
        ..toggleInterest('Music');
      expect(cubit.state.canContinue, isFalse, reason: 'needs 3 interests');
      cubit.toggleInterest('Space');
      await cubit.next();
      expect(cubit.state.step, SetupStep.subjects);
    });

    test('changing the board resets the class and subject feelings', () {
      final cubit = build()
        ..setBoard('CBSE')
        ..setGrade(7)
        ..toggleSubject('maths', SubjectFeeling.love);
      cubit.setBoard('CBSE');
      expect(cubit.state.grade, 7, reason: 'same board keeps the class');
      cubit.setBoard('ICSE');
      expect(cubit.state.board, 'ICSE');
      expect(cubit.state.grade, isNull);
      expect(cubit.state.subjects, isEmpty);
    });

    test('love and tough are exclusive and toggle off', () {
      final cubit = build()
        ..toggleSubject('maths', SubjectFeeling.love)
        ..toggleSubject('maths', SubjectFeeling.tough);
      expect(cubit.state.subjects['maths'], SubjectFeeling.tough);
      cubit.toggleSubject('maths', SubjectFeeling.tough);
      expect(cubit.state.subjects.containsKey('maths'), isFalse);
    });

    test('back moves to the previous step and is false on step 1', () async {
      final cubit = build()
        ..setName('Riya')
        ..setGender(Gender.female);
      await cubit.next();
      expect(cubit.back(), isTrue);
      expect(cubit.state.step, SetupStep.name);
      expect(cubit.back(), isFalse);
    });

    Future<ChildSetupCubit> completeAll({bool consent = true}) async {
      final cubit = build()
        ..acceptConsent(consent)
        ..setName(' Riya ')
        ..setGender(Gender.female);
      await cubit.next();
      cubit
        ..setBoard('CBSE')
        ..setMedium('hi');
      await cubit.next();
      cubit.setGrade(7);
      await cubit.next();
      cubit
        ..toggleInterest('Cricket')
        ..toggleInterest('Music')
        ..toggleInterest('Space');
      await cubit.next();
      cubit.toggleSubject('science', SubjectFeeling.love);
      await cubit.next();
      cubit
        ..setDailyGoal(60)
        ..setBestTime(StudyTime.morning);
      await cubit.next();
      return cubit;
    }

    test(
      'last step creates the child with consent and saves preferences',
      () async {
        final cubit = await completeAll();
        final created = cubit.state.created!;
        expect(created.name, 'Riya');
        expect(created.grade, 7);
        expect(created.language, 'hi');
        expect(students.consentVersion, AppConfig.consentVersion);
        expect(students.lastCreated!.interests, ['Cricket', 'Music', 'Space']);
        final saved = await prefs.load(created.id);
        expect(saved!.dailyGoalMinutes, 60);
        expect(saved.bestTime, StudyTime.morning);
        expect(saved.subjectFeelings, {'science': SubjectFeeling.love});
        expect(saved.monthlyHours, 30);
      },
    );

    test('without consent the profile is not created', () async {
      final cubit = await completeAll(consent: false);
      expect(cubit.state.created, isNull);
      expect(cubit.state.failure?.code, 'CONSENT_REQUIRED');
      expect(students.lastCreated, isNull);
    });

    test('startAnother keeps consent and clears the rest', () async {
      final cubit = await completeAll();
      cubit.startAnother();
      expect(cubit.state.consentAccepted, isTrue);
      expect(cubit.state.created, isNull);
      expect(cubit.state.name, isEmpty);
      expect(cubit.state.step, SetupStep.name);
    });
  });

  group('SetPinCubit', () {
    late MockStudentRepository repo;

    SetPinCubit build([StudentRepository? r]) => SetPinCubit(
      studentId: DemoStudents.aarav.id,
      setPin: SetStudentPin(r ?? repo),
    );

    setUp(() => repo = MockStudentRepository());

    void type(SetPinCubit cubit, String pin) {
      for (final d in pin.split('')) {
        cubit.addDigit(d);
      }
    }

    test('first four digits move to confirm', () {
      final cubit = build();
      type(cubit, '2468');
      expect(cubit.state.stage, PinStage.confirm);
      expect(cubit.state.first, '2468');
      expect(cubit.state.input, isEmpty);
    });

    test('a different confirm PIN is a mismatch and can be retried', () {
      final cubit = build();
      type(cubit, '2468');
      type(cubit, '1111');
      expect(cubit.state.status, PinStatus.mismatch);
      cubit.clearMismatch();
      expect(cubit.state.input, isEmpty);
      expect(cubit.state.stage, PinStage.confirm);
    });

    blocTest<SetPinCubit, SetPinState>(
      'matching PINs are saved',
      build: build,
      act: (cubit) {
        type(cubit, '2468');
        type(cubit, '2468');
      },
      wait: const Duration(milliseconds: 400),
      verify: (cubit) {
        expect(cubit.state.status, PinStatus.saved);
        expect(repo.checkPin(DemoStudents.aarav.id, '2468'), isTrue);
      },
    );

    blocTest<SetPinCubit, SetPinState>(
      'a save failure is reported',
      build: () => build(_FailingPinRepo()),
      act: (cubit) {
        type(cubit, '2468');
        type(cubit, '2468');
      },
      wait: const Duration(milliseconds: 50),
      verify: (cubit) {
        expect(cubit.state.status, PinStatus.failed);
        expect(cubit.state.failure, const Failure.network());
      },
    );

    test('back from confirm returns to the first PIN', () {
      final cubit = build();
      type(cubit, '2468');
      expect(cubit.back(), isTrue);
      expect(cubit.state.stage, PinStage.enter);
      expect(cubit.back(), isFalse);
    });
  });

  test('ChildPreferencesRepository interface is satisfied by the mock', () {
    expect(MockChildPreferencesRepository(), isA<ChildPreferencesRepository>());
  });
}
