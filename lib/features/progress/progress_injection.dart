import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/progress/data/repositories/mock_progress_repository.dart';
import 'package:sahajpath_app/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Registers the progress feature: `GET /students/:id/progress`, `/study-time`, `/mastery`
/// and `/plan/today`, or demo data in mock mode.
void registerProgressFeature(GetIt sl, {bool useMock = AppConfig.useMockData}) {
  if (useMock) {
    sl.registerLazySingleton<ProgressRepository>(MockProgressRepository.new);
  } else {
    sl.registerLazySingleton<ProgressRepository>(
      () => ProgressRepositoryImpl(
        sl(),
        () => sl<ActiveStudentCubit>().state?.id,
        classLabel: () {
          final child = sl<ActiveStudentCubit>().state;
          return child == null
              ? ''
              : ProgressStrings.classBoard(child.grade, child.board);
        },
      ),
    );
  }
}
