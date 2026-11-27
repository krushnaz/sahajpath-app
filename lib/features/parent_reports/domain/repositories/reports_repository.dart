import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';

/// Parent reports. The backend generates reports (and the PDF) from recorded learning events;
/// the app only reads them. Throws `Failure` on error.
abstract interface class ReportsRepository {
  /// Reports tab: latest weekly report and this week's daily reports for the parent's child.
  Future<ReportsOverview> overview();

  Future<WeeklyReport> weeklyReport(String weekId);
}
