import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';

/// What kind of work an assignment is (API `kind`).
enum AssignmentKind {
  homework,
  practice,
  revision,
  remedial,
  quiz,
  chapterTest,
}

/// API `status`. Cancelled assignments are not listed.
enum AssignmentStatus { assigned, completed, cancelled }

/// Who gave the work (API `assignedBy`). SYSTEM = the learning engine's suggestions.
enum Assigner { system, parent, admin }

/// One piece of homework: a published practice set given to the child, with an optional due
/// date (docs/API_DOCUMENTATION.md, "Full Step 3 — Assignments").
class Assignment extends Equatable {
  const Assignment({
    required this.id,
    required this.setId,
    required this.title,
    required this.kind,
    required this.status,
    required this.assignedBy,
    this.subjectName,
    this.dueAt,
    this.overdue = false,
    this.reason = '',
    this.attemptId,
    this.percent,
    this.completedAt,
  });

  final String id;

  /// The practice set to open (`Routes.testIntro(setId)`).
  final String setId;
  final String title;
  final AssignmentKind kind;
  final AssignmentStatus status;
  final Assigner assignedBy;
  final String? subjectName;
  final DateTime? dueAt;

  /// Computed by the server (open and past its due date).
  final bool overdue;

  /// Why it was given: the learning engine's reason or the parent's note ('' when none).
  final String reason;

  /// The attempt that completed it.
  final String? attemptId;
  final int? percent;
  final DateTime? completedAt;

  bool get isOpen => status == AssignmentStatus.assigned;

  @override
  List<Object?> get props => [
    id,
    setId,
    title,
    kind,
    status,
    assignedBy,
    subjectName,
    dueAt,
    overdue,
    reason,
    attemptId,
    percent,
    completedAt,
  ];
}

/// `GET /students/:id/assignments`.
class AssignmentList extends Equatable {
  const AssignmentList({this.open = const [], this.recent = const []});

  /// Open work, earliest due first (no due date last).
  final List<Assignment> open;

  /// Completed in the last 14 days, newest first.
  final List<Assignment> recent;

  bool get isEmpty => open.isEmpty && recent.isEmpty;

  @override
  List<Object?> get props => [open, recent];
}

/// Homework for one child. Used by the child app (their own list) and by the parent (list,
/// give and remove work). The server checks that the child belongs to the signed-in account
/// and that only a parent assigns or removes.
abstract interface class AssignmentRepository {
  Future<AssignmentList> list(String studentId);

  /// Published sets the child can see (`GET /students/:id/practice-sets`), to pick from.
  Future<List<PracticeTask>> assignableSets(String studentId);

  /// Gives a set as homework. Fails with 409 `CONFLICT` when the set is already open for the
  /// child and 422 when the due date is not within the next 60 days.
  Future<Assignment> assign(
    String studentId, {
    required String setId,
    DateTime? dueAt,
    String? note,
  });

  Future<void> remove(String studentId, String assignmentId);
}
