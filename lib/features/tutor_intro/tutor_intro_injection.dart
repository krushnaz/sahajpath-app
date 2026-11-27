import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/mock_warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';

/// Registers the tutor_intro feature. Demo data until the assessment API exists; cubits are
/// created per route because they need the active child.
void registerTutorIntroFeature(GetIt sl) {
  sl.registerLazySingleton<WarmupRepository>(MockWarmupRepository.new);
}
