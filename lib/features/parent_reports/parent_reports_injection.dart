import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';

/// Registers parent reports. Demo data only until the reports API exists.
void registerParentReportsFeature(GetIt sl) {
  sl
    ..registerLazySingleton<ReportsRepository>(MockReportsRepository.new)
    ..registerFactory(() => ReportsOverviewCubit(sl()))
    ..registerFactoryParam<WeeklyReportCubit, String, void>(
      (weekId, _) => WeeklyReportCubit(sl(), weekId),
    );
}
