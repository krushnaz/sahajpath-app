import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';

/// Saved tutor boards against the backend (docs/API_DOCUMENTATION.md, "Full Step 4"):
///   GET /students/:id/tutor/board-sessions             -> { items: [summary] }
///   GET /students/:id/tutor/board-sessions/:sessionId  -> summary + { steps }
class BoardSessionRepositoryImpl implements BoardSessionRepository {
  BoardSessionRepositoryImpl(this._api);

  final ApiClient _api;

  static String _base(String studentId) =>
      '/students/${Uri.encodeComponent(studentId)}/tutor/board-sessions';

  @override
  Future<List<BoardSessionSummary>> list(String studentId) async =>
      parseList(await _api.get(_base(studentId)));

  @override
  Future<BoardSessionDetail> detail(String studentId, String sessionId) async =>
      parseDetail(
        await _api.get('${_base(studentId)}/${Uri.encodeComponent(sessionId)}'),
      );

  /// Public for unit tests.
  static List<BoardSessionSummary> parseList(Object? data) => [
    for (final item in Json.list(Json.map(data)['items'], 'items'))
      parseSummary(item),
  ];

  /// Public for unit tests.
  static BoardSessionSummary parseSummary(Map<String, dynamic> m) {
    String? text(String key) {
      final value = Json.strOrNull(m, key)?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    return BoardSessionSummary(
      sessionId: Json.str(m, 'sessionId'),
      chapterName: text('chapterName'),
      subjectName: text('subjectName'),
      stepCount: Json.intOrNull(m, 'stepCount') ?? 0,
      preview: text('preview'),
      createdAt: Json.date(m, 'createdAt'),
    );
  }

  /// Public for unit tests. Steps that are not objects are skipped.
  static BoardSessionDetail parseDetail(Object? data) {
    final m = Json.map(data, 'board session');
    final steps = m['steps'];
    return BoardSessionDetail(
      summary: parseSummary(m),
      steps: steps is List
          ? [
              for (final s in steps)
                if (s is Map) s.cast<String, dynamic>(),
            ]
          : const [],
    );
  }
}
