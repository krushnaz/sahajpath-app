import 'package:equatable/equatable.dart';

enum PracticeKind { quiz, test, homework, practice }

/// Where a task stands for the child.
enum PracticeState {
  /// Can be started now.
  notStarted,

  /// Scheduled; opens later ("Opens Friday, 5 PM").
  scheduled,

  /// Submitted and marked.
  checked,
}

/// Practice tab read model.
class PracticeOverview extends Equatable {
  const PracticeOverview({
    required this.dueCount,
    required this.upcomingCount,
    required this.doneThisWeek,
    required this.dueToday,
    required this.upcoming,
    this.weakSpot,
    this.library = false,
  });

  final int dueCount;
  final int upcomingCount;
  final int doneThisWeek;
  final List<PracticeTask> dueToday;
  final List<PracticeTask> upcoming;

  /// Short set picked from the child's weakest concept (null when nothing is weak).
  final WeakSpotPractice? weakSpot;

  /// True for the backend practice-set library: [dueToday] holds sets not tried yet ("To do")
  /// and [upcoming] sets already attempted ("Done"). There are no due dates in this mode.
  final bool library;

  bool get allCaughtUp => dueToday.isEmpty && (!library || upcoming.isEmpty);

  List<PracticeTask> get all => [...dueToday, ...upcoming];

  @override
  List<Object?> get props => [
    dueCount,
    upcomingCount,
    doneThisWeek,
    dueToday,
    upcoming,
    weakSpot,
    library,
  ];
}

class PracticeTask extends Equatable {
  const PracticeTask({
    required this.id,
    required this.title,
    required this.kind,
    required this.state,
    required this.detail,
    required this.footnote,
    this.badge,
    this.subject,
    this.difficulty,
  });

  /// Test id for the intro/attempt/result routes.
  final String id;
  final String title;
  final PracticeKind kind;
  final PracticeState state;

  /// "Science · 10 questions · 15 min".
  final String detail;

  /// "Not started", "Opens Friday, 5 PM", "Checked by your tutor".
  final String footnote;

  /// Right badge: "Due 7 PM", "Fri", "8 / 10".
  final String? badge;

  /// Subject name, used by the filter (null in demo data).
  final String? subject;

  /// `EASY` | `MEDIUM` | `HARD` from the backend; null when not set.
  final String? difficulty;

  @override
  List<Object?> get props => [
    id,
    title,
    kind,
    state,
    detail,
    footnote,
    badge,
    subject,
    difficulty,
  ];
}

class WeakSpotPractice extends Equatable {
  const WeakSpotPractice({required this.testId, required this.description});

  final String testId;

  /// "5 questions on Decimals, picked for you".
  final String description;

  @override
  List<Object?> get props => [testId, description];
}
