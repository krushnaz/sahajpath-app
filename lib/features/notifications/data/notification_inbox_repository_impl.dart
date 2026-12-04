import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';

/// Inbox against the backend (docs/API_DOCUMENTATION.md, "Full Step 5"):
///   GET  /me/notifications?before=&limit=  -> { items, unread, nextBefore }
///   POST /me/notifications/:id/read        -> 204 (404 when not yours)
///   POST /me/notifications/read-all        -> { updated }
class NotificationInboxRepositoryImpl implements NotificationInboxRepository {
  NotificationInboxRepositoryImpl(this._api);

  final ApiClient _api;

  static const maxLimit = 50;

  @override
  Future<InboxPage> list({DateTime? before, int limit = maxLimit}) async =>
      parse(
        await _api.get(
          '/me/notifications',
          query: {
            'limit': limit.clamp(1, maxLimit),
            if (before != null) 'before': before.toUtc().toIso8601String(),
          },
        ),
      );

  @override
  Future<void> markRead(String id) async {
    await _api.post('/me/notifications/${Uri.encodeComponent(id)}/read');
  }

  @override
  Future<int> markAllRead() async {
    final body = await _api.post('/me/notifications/read-all');
    return body is Map ? Json.integer(Json.map(body), 'updated', 0) : 0;
  }

  /// Maps `GET /me/notifications` (public for tests). Items without an id or date are skipped.
  static InboxPage parse(Object? body) {
    final data = Json.map(body, 'notifications');
    String? nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;
    return InboxPage(
      items: [
        for (final n in Json.list(data['items'], 'items'))
          if (nonEmpty(Json.strOrNull(n, 'id')) case final id?)
            if (Json.date(n, 'createdAt') case final createdAt?)
              InboxNotification(
                id: id,
                kind: Json.strOrNull(n, 'kind') ?? '',
                studentId: nonEmpty(Json.strOrNull(n, 'studentId')),
                title: Json.strOrNull(n, 'title') ?? '',
                body: Json.strOrNull(n, 'body') ?? '',
                route: nonEmpty(Json.strOrNull(n, 'route')),
                read: Json.boolean(n, 'read'),
                createdAt: createdAt.toLocal(),
              ),
      ],
      unread: Json.integer(data, 'unread', 0),
      nextBefore: Json.date(data, 'nextBefore'),
    );
  }
}
