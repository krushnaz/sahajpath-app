import 'package:equatable/equatable.dart';

/// One item of the signed-in parent's or child's inbox (`GET /me/notifications`, Full Step 5).
/// The server writes [title] and [body]; the app shows them as sent.
class InboxNotification extends Equatable {
  const InboxNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.studentId,
    this.route,
  });

  final String id;

  /// HOMEWORK_DUE, HOMEWORK_OVERDUE, LOW_SCORE, MISSED_DAYS, INACTIVE, REVISION_DUE (or a
  /// newer kind this build does not know).
  final String kind;
  final String? studentId;
  final String title;
  final String body;

  /// Server route to open ("/homework", "/parent/reports"...); see `notificationTarget`.
  final String? route;
  final bool read;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    kind,
    studentId,
    title,
    body,
    route,
    read,
    createdAt,
  ];
}

/// One page of the inbox, newest first.
class InboxPage extends Equatable {
  const InboxPage({required this.items, required this.unread, this.nextBefore});

  final List<InboxNotification> items;

  /// Unread count over the whole inbox (not only this page).
  final int unread;

  /// Cursor for the next (older) page; null on the last page.
  final DateTime? nextBefore;

  @override
  List<Object?> get props => [items, unread, nextBefore];
}

/// The signed-in account's own inbox. The bearer token decides whose inbox it is (parent or
/// child); the backend never returns another account's items.
abstract interface class NotificationInboxRepository {
  /// Newest first; [before] is a previous page's [InboxPage.nextBefore]. [limit] ≤ 50.
  Future<InboxPage> list({DateTime? before, int limit = 50});

  Future<void> markRead(String id);

  /// Returns how many items changed.
  Future<int> markAllRead();
}
