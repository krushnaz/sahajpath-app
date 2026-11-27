import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';

/// Reports tab.
class ReportsOverviewCubit extends LoadCubit<ReportsOverview> {
  ReportsOverviewCubit(this._repository);

  final ReportsRepository _repository;

  @override
  Future<ReportsOverview> fetch() => _repository.overview();
}

/// Weekly report screen and its PDF preview.
class WeeklyReportCubit extends LoadCubit<WeeklyReport> {
  WeeklyReportCubit(this._repository, this.weekId);

  final ReportsRepository _repository;
  final String weekId;

  @override
  Future<WeeklyReport> fetch() => _repository.weeklyReport(weekId);
}
