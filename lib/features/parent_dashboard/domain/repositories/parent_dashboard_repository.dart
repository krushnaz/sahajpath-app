import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';

/// Parent-facing summaries. Everything is scoped to the signed-in parent's own children: the
/// backend must reject any [studentId] that is not theirs (never trust the client for this).
abstract interface class ParentDashboardRepository {
  /// Display name of the signed-in parent ("Neha").
  Future<String> parentFirstName();

  /// "Today" for reporting purposes (server date, Asia/Kolkata).
  Future<DateTime> today();

  Future<ChildTodaySummary> todaySummary(String studentId);
  Future<DailyReport> dailyReport(String studentId, DateTime date);

  /// The parent's inbox, newest first (real: `GET /me/notifications`, first 50).
  Future<List<ParentAlert>> alerts();
  Future<void> markAlertsRead();

  /// Marks one alert read (when the parent opens it).
  Future<void> markAlertRead(String id);

  /// Sends the child an in-app study reminder.
  Future<void> remindChild(String studentId);
  Future<EveningSummary> eveningSummary();
}
