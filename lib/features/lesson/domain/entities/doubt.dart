import 'package:equatable/equatable.dart';

enum DoubtInputMode { voice, typed }

/// A doubt asked while a lesson is paused.
class DoubtQuestion extends Equatable {
  const DoubtQuestion({
    required this.lessonId,
    required this.at,
    required this.text,
    required this.mode,
    this.rephrase = false,
  });

  final String lessonId;

  /// Video position the doubt is about.
  final Duration at;
  final String text;
  final DoubtInputMode mode;

  /// "Explain it differently": ask for a new explanation of the same doubt.
  final bool rephrase;

  @override
  List<Object?> get props => [lessonId, at, text, mode, rephrase];
}

/// The tutor's grounded answer. Every field comes from the backend: the client renders it and
/// never composes board content or citations itself.
class TutorExplanation extends Equatable {
  const TutorExplanation({
    required this.board,
    this.diagram = BoardDiagram.none,
    this.citation,
    this.voiceUsed = Duration.zero,
  });

  final List<BoardLine> board;
  final BoardDiagram diagram;

  /// Textbook source of the answer. Null when retrieval found no approved source; the UI
  /// then shows no citation rather than inventing one.
  final Citation? citation;

  /// Live-voice time this answer used (counts against the daily allowance).
  final Duration voiceUsed;

  @override
  List<Object?> get props => [board, diagram, citation, voiceUsed];
}

/// Template diagrams the blackboard can draw.
enum BoardDiagram { none, reflection }

/// One line of chalk text, made of plain and highlighted (yellow) spans.
class BoardLine extends Equatable {
  const BoardLine(this.spans, {this.large = false});

  final List<BoardSpan> spans;

  /// Headline line ("Why is ∠i = ∠r ?").
  final bool large;

  @override
  List<Object?> get props => [spans, large];
}

class BoardSpan extends Equatable {
  const BoardSpan(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  List<Object?> get props => [text, highlight];
}

/// Display label of a server-verified textbook source ("From your textbook · Ch 4, page 58").
class Citation extends Equatable {
  const Citation(this.label);

  final String label;

  @override
  List<Object?> get props => [label];
}
