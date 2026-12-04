import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/mock_student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/student_account_repository_impl.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';

/// Registers the student_account feature: `/students/:id/account` and `/preferences`, or demo
/// data in mock mode. Requires the child setup feature (`SetupOptionsRepository`) in real
/// mode and the shared [StudentRepository] in mock mode.
void registerStudentAccountFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<StudentAccountRepository>(
      () => MockStudentAccountRepository(sl()),
    );
  } else {
    sl.registerLazySingleton<StudentAccountRepository>(
      () => StudentAccountRepositoryImpl(sl(), sl(), inbox: sl()),
    );
  }
}
