import 'package:intl/intl.dart';
import 'package:sahajpath_app/core/routing/routes.dart';

/// Where tapping a notification goes: an app [location], opened with `push` (a full-screen
/// page) or `go` (a tab root).
typedef NotificationTarget = ({String location, bool push});

/// Maps a server `route` (Full Step 5 notifications and push `data.route`) to an app route.
/// Unknown or missing routes return null: the caller stays on the list. The router's redirect
/// still applies, so a child can never open a parent-only page from here.
NotificationTarget? notificationTarget(String? serverRoute) =>
    switch (serverRoute?.trim()) {
      '/homework' => (location: Routes.homework, push: true),
      '/home' => (location: Routes.home, push: false),
      // The app's parent home is `/parent`; the server says `/parent/home`.
      '/parent/home' || '/parent' => (location: Routes.parentHome, push: false),
      '/parent/reports' => (location: Routes.parentReports, push: false),
      // DELETION_SCHEDULED (Full Step 8): the pending deletion and its "Cancel" are in Settings.
      '/parent/settings' => (location: Routes.parentSettings, push: false),
      // A stored daily/weekly report (Full Step 6, kinds DAILY_REPORT / WEEKLY_REPORT).
      final String r when _storedReport.hasMatch(r) => (
        location: Routes.storedReport(_storedReport.firstMatch(r)!.group(1)!),
        push: true,
      ),
      _ => null,
    };

/// `/parent/reports/<id>` with exactly one id segment.
final _storedReport = RegExp(r'^/parent/reports/([^/?#]+)/?$');

/// True for a location that opens a report (the Reports tab or one stored report).
bool _isReport(String? location) =>
    location == Routes.parentReports ||
    (location?.startsWith('/parent/report/saved/') ?? false);

/// Copy shared by the parent Alerts and the child Notifications lists.
abstract final class NotificationStrings {
  static const open = 'Open';
  static const openHomework = 'Open homework';
  static const viewReport = 'View report';
  static const gotIt = 'Got it';

  /// Action button text for a server route ("Got it" when the route opens nothing).
  static String actionFor(String? serverRoute) {
    final location = notificationTarget(serverRoute)?.location;
    if (_isReport(location)) return viewReport;
    return switch (location) {
      Routes.homework => openHomework,
      null => gotIt,
      _ => open,
    };
  }

  /// "Just now", "5 min ago", "3 h ago", "Yesterday", "2 Dec".
  static String timeLabel(DateTime at, DateTime now) {
    final diff = now.difference(at);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    if (day == today) return '${diff.inHours} h ago';
    if (today.difference(day).inDays == 1) return 'Yesterday';
    return DateFormat('d MMM').format(at);
  }
}
