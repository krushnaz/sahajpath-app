import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/reports_repository_impl.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';

/// Registers parent reports: `/parents/me/reports`, or demo data in mock mode. Children for the
/// switcher come from the shared `ListStudents` (the parent's own children only).
void registerParentReportsFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<ReportsRepository>(MockReportsRepository.new);
  } else {
    sl.registerLazySingleton<ReportsRepository>(
      () => ReportsRepositoryImpl(sl()),
    );
  }
  sl
    ..registerFactory(() => ReportsOverviewCubit(sl(), sl()))
    ..registerFactoryParam<WeeklyReportCubit, String, String?>(
      (weekId, childId) => WeeklyReportCubit(sl(), weekId, childId: childId),
    )
    ..registerFactoryParam<StoredReportCubit, String, void>(
      (reportId, _) => StoredReportCubit(sl(), reportId),
    );
}
