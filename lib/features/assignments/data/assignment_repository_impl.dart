import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/practice/data/repositories/practice_repository_impl.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';

/// Assignments (homework) against the backend (docs/API_DOCUMENTATION.md, "Full Step 3"):
///   GET    /students/:id/assignments                  -> { open, recent }
///   POST   /students/:id/assignments                  -> Assignment (parent only)
///   DELETE /students/:id/assignments/:assignmentId    -> 204 (parent only)
///   GET    /students/:id/practice-sets                -> { items } (sets to pick from)
///
/// The same calls serve the child (own list) and the parent (any of their own children); the
/// server checks ownership and roles. Errors arrive as `Failure`s with the server's message.
class AssignmentRepositoryImpl implements AssignmentRepository {
  AssignmentRepositoryImpl(this._api);

  final ApiClient _api;

  static String _base(String studentId) =>
      '/students/${Uri.encodeComponent(studentId)}';

  @override
  Future<AssignmentList> list(String studentId) async =>
      parseList(await _api.get('${_base(studentId)}/assignments'));

  @override
  Future<List<PracticeTask>> assignableSets(String studentId) async {
    final data = Json.map(await _api.get('${_base(studentId)}/practice-sets'));
    return [
      for (final s in Json.list(data['items'], 'items'))
        PracticeRepositoryImpl.task(s).$1,
    ];
  }

  @override
  Future<Assignment> assign(
    String studentId, {
    required String setId,
    DateTime? dueAt,
    String? note,
  }) async => parseAssignment(
    Json.map(
      await _api.post(
        '${_base(studentId)}/assignments',
        body: assignBody(setId: setId, dueAt: dueAt, note: note),
      ),
      'assignment',
    ),
  );

  @override
  Future<void> remove(String studentId, String assignmentId) async {
    await _api.delete(
      '${_base(studentId)}/assignments/${Uri.encodeComponent(assignmentId)}',
    );
  }

  /// Body of `POST /assignments` (public for tests). The kind is left to the server's default
  /// (test → CHAPTER_TEST, quiz → QUIZ, else HOMEWORK).
  static Map<String, Object> assignBody({
    required String setId,
    DateTime? dueAt,
    String? note,
  }) {
    final text = note?.trim() ?? '';
    return {
      'setId': setId,
      if (dueAt != null) 'dueAt': dueAt.toUtc().toIso8601String(),
      if (text.isNotEmpty) 'note': text,
    };
  }

  /// `{ open, recent }` (public for tests).
  static AssignmentList parseList(Object? body) {
    final data = Json.map(body, 'assignments');
    return AssignmentList(
      open: Json.list(data['open'], 'open').map(parseAssignment).toList(),
      recent: Json.list(data['recent'], 'recent').map(parseAssignment).toList(),
    );
  }

  /// One `Assignment` (public for tests). Unknown codes fall back to the safest meaning.
  static Assignment parseAssignment(Map<String, dynamic> a) {
    final subject = Json.strOrNull(a, 'subjectName');
    return Assignment(
      id: Json.str(a, 'id'),
      setId: Json.str(a, 'setId'),
      title: Json.strOrNull(a, 'title') ?? '',
      kind: switch (Json.strOrNull(a, 'kind')) {
        'PRACTICE' => AssignmentKind.practice,
        'REVISION' => AssignmentKind.revision,
        'REMEDIAL' => AssignmentKind.remedial,
        'QUIZ' => AssignmentKind.quiz,
        'CHAPTER_TEST' => AssignmentKind.chapterTest,
        _ => AssignmentKind.homework,
      },
      status: switch (Json.strOrNull(a, 'status')) {
        'COMPLETED' => AssignmentStatus.completed,
        'CANCELLED' => AssignmentStatus.cancelled,
        _ => AssignmentStatus.assigned,
      },
      assignedBy: switch (Json.strOrNull(a, 'assignedBy')) {
        'PARENT' => Assigner.parent,
        'ADMIN' => Assigner.admin,
        _ => Assigner.system,
      },
      subjectName: subject == null || subject.isEmpty ? null : subject,
      dueAt: Json.date(a, 'dueAt'),
      overdue: Json.boolean(a, 'overdue'),
      reason: (Json.strOrNull(a, 'reason') ?? '').trim(),
      attemptId: Json.strOrNull(a, 'attemptId'),
      percent: Json.intOrNull(a, 'percent'),
      completedAt: Json.date(a, 'completedAt'),
    );
  }
}
