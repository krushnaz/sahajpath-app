import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/parent_settings_repository_impl.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';

/// Registers parent settings. Children come from the shared student repository
/// (`ListStudents`, `SetStudentPin`). In real mode the parent profile comes from
/// `GET/PATCH /parents/me`; demo data otherwise.
void registerParentSettingsFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<ParentSettingsRepository>(
      MockParentSettingsRepository.new,
    );
  } else {
    sl.registerLazySingleton<ParentSettingsRepository>(
      () => ParentSettingsRepositoryImpl(sl()),
    );
  }
  sl
    ..registerFactory(() => ParentSettingsCubit(sl(), sl()))
    ..registerFactory(() => PrivacyCubit(sl(), sl()))
    ..registerFactory(() => DeleteAccountCubit(sl(), sl()))
    ..registerFactoryParam<ChildProfileCubit, String, void>(
      (studentId, _) => ChildProfileCubit(sl(), sl(), studentId),
    )
    ..registerFactoryParam<ResetPinCubit, String, void>(
      (studentId, _) => ResetPinCubit(sl(), studentId),
    );
}
