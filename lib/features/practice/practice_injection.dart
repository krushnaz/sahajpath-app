import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/practice/data/repositories/mock_practice_repositories.dart';
import 'package:sahajpath_app/features/practice/data/repositories/practice_repository_impl.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Registers the practice feature: the practice-set and attempt API of the active child, or
/// the demo homework/tests in mock mode.
void registerPracticeFeature(GetIt sl, {bool useMock = AppConfig.useMockData}) {
  if (useMock) {
    sl
      ..registerLazySingleton<PracticeRepository>(MockPracticeRepository.new)
      ..registerLazySingleton<TestRepository>(MockTestRepository.new);
  } else {
    // One instance for both interfaces: the result screens read the attempt just submitted.
    sl
      ..registerLazySingleton(
        () => PracticeRepositoryImpl(
          sl(),
          () => sl<ActiveStudentCubit>().state?.id,
        ),
      )
      ..registerLazySingleton<PracticeRepository>(
        () => sl<PracticeRepositoryImpl>(),
      )
      ..registerLazySingleton<TestRepository>(
        () => sl<PracticeRepositoryImpl>(),
      );
  }
}
