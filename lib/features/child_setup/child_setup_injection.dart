import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/mock_child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';

/// Registers child setup. Requires `CreateStudent` and `SetStudentPin` (child profiles).
///
/// Options (boards → classes → subjects, languages, interests) come from Master Admin through
/// `GET /setup-options` in real mode. Learning preferences (subject feelings, daily goal, best
/// time) have no backend contract yet, so they stay on the device (mock) in every mode.
void registerChildSetupFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<SetupOptionsRepository>(
      MockSetupOptionsRepository.new,
    );
  } else {
    sl.registerLazySingleton<SetupOptionsRepository>(
      () => SetupOptionsRepositoryImpl(sl()),
    );
  }
  sl
    ..registerLazySingleton<ChildPreferencesRepository>(
      MockChildPreferencesRepository.new,
    )
    ..registerLazySingleton(() => SaveLearningPreferences(sl()))
    ..registerFactory(() => SetupOptionsCubit(sl()))
    ..registerFactory(
      () => ChildSetupCubit(createStudent: sl(), savePreferences: sl()),
    );
}
