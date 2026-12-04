import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/home_repository_impl.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/mock_home_repository.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';

/// Registers the student_home feature: `GET /students/:id/home`, or demo data in mock mode.
void registerStudentHomeFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<HomeRepository>(MockHomeRepository.new);
  } else {
    sl.registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(sl(), inbox: sl()),
    );
  }
}
