import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';

/// Homework, tests and weak-spot practice for the active child.
abstract interface class PracticeRepository {
  Future<PracticeOverview> overview();
}

/// Test attempts. Marking happens on the backend (AI marking against the approved textbook
/// content); the client submits answers and only displays the marks and feedback it gets back.
abstract interface class TestRepository {
  /// 409 codes of a timed submission (docs/API_DOCUMENTATION.md, "Full Step 3").
  static const timeUpCode = 'TEST_TIME_UP';
  static const notStartedCode = 'TEST_NOT_STARTED';

  /// True when marking takes a while and [marking] streams progress (the "Checking your
  /// answers" screen). False when the result is ready as soon as [submit] returns.
  bool get liveMarking;

  Future<TestPaper> paper(String testId);

  /// Starts (or resumes) the server countdown of a timed set before its questions are shown.
  /// Null when there is no server timer (demo data): the attempt then counts down locally
  /// from [TestPaper.timeLimit].
  Future<TestTimer?> startTimer(String testId);

  /// Throws a `Failure` with code [timeUpCode] or [notStartedCode] (409) when the server no
  /// longer accepts a timed attempt; the child must start the test again.
  Future<void> submit(TestSubmission submission);

  /// Marking progress for the last submission; completes after an event with `done: true`.
  Stream<MarkingProgress> marking(String testId);

  Future<TestResult> result(String testId);

  Future<AnswerReview> review(String testId, String questionId);
}
