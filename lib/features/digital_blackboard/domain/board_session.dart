import 'package:equatable/equatable.dart';

/// One saved tutor blackboard (Step 4, BRD-05): a live conversation in which the tutor wrote on
/// the board (`GET /students/{id}/tutor/board-sessions`).
class BoardSessionSummary extends Equatable {
  const BoardSessionSummary({
    required this.sessionId,
    required this.stepCount,
    this.chapterName,
    this.subjectName,
    this.preview,
    this.createdAt,
  });

  final String sessionId;
  final String? chapterName;
  final String? subjectName;
  final int stepCount;

  /// The first words written on the board.
  final String? preview;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    sessionId,
    chapterName,
    subjectName,
    stepCount,
    preview,
    createdAt,
  ];
}

/// A saved board with its steps for replay (`GET .../board-sessions/{sessionId}`). The steps
/// stay as the server sent them: the replay page (board.js) draws them.
class BoardSessionDetail extends Equatable {
  const BoardSessionDetail({required this.summary, required this.steps});

  final BoardSessionSummary summary;
  final List<Map<String, dynamic>> steps;

  @override
  List<Object?> get props => [summary, steps];
}

/// Saved boards of one child. The server returns only the signed-in family's own children
/// (other families get 404).
abstract interface class BoardSessionRepository {
  Future<List<BoardSessionSummary>> list(String studentId);

  Future<BoardSessionDetail> detail(String studentId, String sessionId);
}
