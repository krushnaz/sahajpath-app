import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/student_login_cubit.dart';

/// Registers authentication. Requires [ApiClient]/[SecureStore] (real) or
/// [MockStudentRepository] (mock) to be registered first.
void registerAuthenticationFeature(GetIt sl, {required bool useMock}) {
  if (useMock) {
    sl.registerLazySingleton<AuthRepository>(() => MockAuthRepository(sl()));
  } else {
    sl
      ..registerLazySingleton<AuthRepositoryImpl>(
        () => AuthRepositoryImpl(sl(), sl()),
      )
      ..registerLazySingleton<AuthRepository>(() => sl<AuthRepositoryImpl>());
  }
  sl
    ..registerLazySingleton(() => RequestOtp(sl()))
    ..registerLazySingleton(() => VerifyOtp(sl()))
    ..registerLazySingleton(() => StudentPinLogin(sl()))
    ..registerLazySingleton(() => RestoreSession(sl()))
    ..registerLazySingleton(() => SignOut(sl()))
    ..registerLazySingleton(() => EndChildSession(sl()))
    ..registerLazySingleton(
      () => SessionCubit(
        restoreSession: sl(),
        signOut: sl(),
        endChildSession: sl(),
        pushTokens: sl(),
      ),
    )
    ..registerFactory(() => OtpLoginCubit(requestOtp: sl(), verifyOtp: sl()))
    ..registerFactory(() => StudentLoginCubit(sl()));
}
