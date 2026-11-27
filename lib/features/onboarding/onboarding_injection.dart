import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/onboarding/presentation/bloc/intro_cubit.dart';

/// Registers the onboarding feature. [IntroCubit] is app-wide: the router reads it.
void registerOnboardingFeature(GetIt sl) {
  sl.registerLazySingleton(() => IntroCubit(sl()));
}
