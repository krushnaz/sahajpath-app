import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/mock_home_repository.dart';
import 'package:sahajpath_app/features/student_home/presentation/bloc/home_cubit.dart';

void main() {
  test('greeting period follows the clock', () {
    expect(
      HomeCubit.periodFor(DateTime(2026, 11, 24, 8)),
      GreetingPeriod.morning,
    );
    expect(
      HomeCubit.periodFor(DateTime(2026, 11, 24, 13)),
      GreetingPeriod.afternoon,
    );
    expect(
      HomeCubit.periodFor(DateTime(2026, 11, 24, 19)),
      GreetingPeriod.evening,
    );
  });

  test('home loads overview and plan progress', () async {
    final cubit = HomeCubit(
      MockHomeRepository(),
      'stu_aarav',
      now: () => DateTime(2026, 11, 24, 19),
    );
    await cubit.load();
    expect(cubit.state.status, LoadStatus.success);
    final view = cubit.state.data!;
    expect(view.period, GreetingPeriod.evening);
    expect(view.overview.plan.done, 2);
    expect(view.overview.plan.progress, 0.5);
    expect(view.overview.continueLesson!.lessonId, 'sci-4-2');
  });
}
