import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/mock_parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/parent_dashboard_repository_impl.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';

/// Registers the parent_dashboard feature: `GET /parents/me/dashboard`, or demo data in mock
/// mode. Children come from the shared [StudentRepository], so only the parent's own children
/// resolve.
void registerParentDashboardFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<ParentDashboardRepository>(
      () => MockParentDashboardRepository(sl()),
    );
  } else {
    sl.registerLazySingleton<ParentDashboardRepository>(
      () => ParentDashboardRepositoryImpl(sl(), sl(), inbox: sl()),
    );
  }
}
