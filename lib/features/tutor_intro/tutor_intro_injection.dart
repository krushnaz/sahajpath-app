import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/mock_warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/warmup_repository_impl.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';

/// Registers the tutor_intro feature: `/students/:id/starting-check`, or demo data in mock
/// mode. Cubits are created per route because they need the active child.
void registerTutorIntroFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<WarmupRepository>(MockWarmupRepository.new);
  } else {
    sl.registerLazySingleton<WarmupRepository>(
      () => WarmupRepositoryImpl(sl()),
    );
  }
}
