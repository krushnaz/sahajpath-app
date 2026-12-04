import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';

/// Parent reports. The backend generates reports (and the PDF) from recorded learning events;
/// the app only reads them. Every call is scoped to the signed-in parent's own children (the
/// server answers 404 for anyone else's). Throws `Failure` on error.
abstract interface class ReportsRepository {
  /// Reports tab: latest weekly report and this week's daily reports for [childId] (null = the
  /// family's first child).
  Future<ReportsOverview> overview({String? childId});

  /// Live weekly view (Step 1) for [childId] (null = the child of the last overview).
  Future<WeeklyReport> weeklyReport(String weekId, {String? childId});

  /// Stored reports, newest first (Full Step 6).
  Future<ReportHistoryPage> history({
    String? childId,
    StoredReportType? type,
    DateTime? before,
  });

  /// One stored report.
  Future<StoredReport> report(String id);

  /// Download link of a stored report's PDF; 404 `NOT_FOUND` while there is no PDF.
  Future<ReportPdfLink> pdfUrl(String id);
}
