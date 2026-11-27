import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/learn/data/repositories/learn_repository_impl.dart';
import 'package:sahajpath_app/features/learn/data/repositories/mock_learn_repository.dart';
import 'package:sahajpath_app/features/learn/domain/repositories/learn_repository.dart';

/// Registers the learn feature: the student library API, or the demo curriculum in mock mode.
void registerLearnFeature(GetIt sl, {bool useMock = AppConfig.useMockData}) {
  if (useMock) {
    sl
      ..registerLazySingleton(MockLearnRepository.new)
      ..registerLazySingleton<LearnRepository>(() => sl<MockLearnRepository>());
  } else {
    sl.registerLazySingleton<LearnRepository>(() => LearnRepositoryImpl(sl()));
  }
}
