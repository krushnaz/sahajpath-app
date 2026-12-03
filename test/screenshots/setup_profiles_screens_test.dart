@Tags(['screenshot'])
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/student_login_cubit.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/mock_child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/set_pin_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/child_setup_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/consent_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/set_pin_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/setup_done_page.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/pages/enter_pin_page.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/pages/profiles_page.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/students_cubit.dart';

import '../support/screenshot.dart';

void main() {
  final students = MockStudentRepository();

  /// Master Admin setup options (demo values in tests).
  BlocProvider<SetupOptionsCubit> options() => BlocProvider<SetupOptionsCubit>(
    create: (_) => SetupOptionsCubit(MockSetupOptionsRepository())..load(),
  );

  /// A setup cubit pre-filled like the design (Aarav, Class 6, CBSE, English…).
  ChildSetupCubit setup({
    SetupStep step = SetupStep.name,
    bool created = false,
  }) {
    final cubit = ChildSetupCubit(
      createStudent: CreateStudent(students),
      savePreferences: SaveLearningPreferences(
        MockChildPreferencesRepository(),
      ),
    );
    cubit.emit(
      ChildSetupState(
        consentAccepted: true,
        step: step,
        name: 'Aarav',
        grade: 6,
        board: 'CBSE',
        interests: const {'Cricket', 'Space', 'Coding'},
        subjects: const {
          'maths': SubjectFeeling.love,
          'science': SubjectFeeling.love,
          'hindi': SubjectFeeling.tough,
          'social_science': SubjectFeeling.tough,
          'computer': SubjectFeeling.love,
        },
        dailyGoalMinutes: 180,
        created: created ? DemoStudents.aarav : null,
        preferences: created
            ? const LearningPreferences(
                medium: 'en',
                subjectFeelings: {
                  'maths': SubjectFeeling.love,
                  'science': SubjectFeeling.love,
                  'hindi': SubjectFeeling.tough,
                },
                dailyGoalMinutes: 180,
                bestTime: StudyTime.evening,
                reminderEnabled: true,
              )
            : null,
      ),
    );
    return cubit;
  }

  Future<void> step(WidgetTester t, String name, SetupStep s) => shoot(
    t,
    name,
    const ChildSetupPage(),
    providers: [
      BlocProvider<ChildSetupCubit>(create: (_) => setup(step: s)),
      options(),
    ],
  );

  testWidgets(
    '06 consent',
    (t) => shoot(
      t,
      '06_consent',
      const ConsentPage(),
      providers: [BlocProvider<ChildSetupCubit>(create: (_) => setup())],
    ),
  );
  testWidgets('07 name', (t) => step(t, '07_name', SetupStep.name));
  testWidgets('07 class', (t) => step(t, '07_class', SetupStep.grade));
  testWidgets('07 board', (t) => step(t, '07_board', SetupStep.board));
  testWidgets(
    '07 interests',
    (t) => step(t, '07_interests', SetupStep.interests),
  );
  testWidgets('08 subjects', (t) => step(t, '08_subjects', SetupStep.subjects));
  testWidgets('08 goal', (t) => step(t, '08_goal', SetupStep.goal));
  testWidgets(
    '08 all set',
    (t) => shoot(
      t,
      '08_all_set',
      const SetupDonePage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<ChildSetupCubit>(create: (_) => setup(created: true)),
        options(),
      ],
    ),
  );

  SetPinCubit pin(String typed, {bool confirm = false}) {
    final cubit = SetPinCubit(
      studentId: DemoStudents.aarav.id,
      setPin: SetStudentPin(students),
    );
    if (confirm) {
      cubit.emit(
        SetPinState(
          stage: PinStage.confirm,
          first: typed,
          input: typed,
          status: PinStatus.saving,
        ),
      );
    } else {
      cubit.emit(SetPinState(input: typed));
    }
    return cubit;
  }

  testWidgets(
    '09 set pin',
    (t) => shoot(
      t,
      '09_set_pin',
      const SetPinPage(),
      providers: [
        BlocProvider<ChildSetupCubit>(create: (_) => setup(created: true)),
        BlocProvider<SetPinCubit>(create: (_) => pin('24')),
      ],
    ),
  );
  testWidgets(
    '09 confirm pin',
    (t) => shoot(
      t,
      '09_confirm_pin',
      const SetPinPage(),
      providers: [
        BlocProvider<ChildSetupCubit>(create: (_) => setup(created: true)),
        BlocProvider<SetPinCubit>(create: (_) => pin('2468', confirm: true)),
      ],
    ),
  );
  testWidgets(
    '09 who is learning',
    (t) => shoot(
      t,
      '09_whos_learning',
      const ProfilesPage(),
      providers: [
        BlocProvider<StudentsCubit>(
          create: (_) => StudentsCubit(ListStudents(students))
            ..emit(
              const StudentsState(
                status: StudentsStatus.loaded,
                students: [DemoStudents.aarav, DemoStudents.anya],
              ),
            ),
        ),
      ],
    ),
  );
  testWidgets(
    '09 enter pin',
    (t) => shoot(
      t,
      '09_enter_pin',
      const EnterPinPage(student: DemoStudents.aarav),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<StudentLoginCubit>(
          create: (_) =>
              StudentLoginCubit(StudentPinLogin(MockAuthRepository(students))),
        ),
      ],
    ),
  );

  test('interface import kept', () {
    expect(MockChildPreferencesRepository(), isA<ChildPreferencesRepository>());
  });
}
