import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';

enum AttemptStatus {
  loading,
  inProgress,
  submitting,
  submitted,
  failure,

  /// The server refused a timed submission (time up, or the test was not started); the child
  /// can start the test again.
  expired,
}

class TestAttemptState extends Equatable {
  const TestAttemptState({
    this.status = AttemptStatus.loading,
    this.paper,
    this.index = 0,
    this.answers = const {},
    this.flagged = const {},
    this.remaining = Duration.zero,
    this.elapsed = Duration.zero,
    this.timedOut = false,
    this.failure,
  });

  final AttemptStatus status;
  final TestPaper? paper;

  /// Current question (0-based).
  final int index;

  /// Question id → option index (as text) for MCQs, or the written answer.
  final Map<String, String> answers;
  final Set<String> flagged;
  final Duration remaining;

  /// Time spent so far (shown instead of a countdown for untimed sets).
  final Duration elapsed;
  final bool timedOut;
  final Failure? failure;

  TestQuestion? get question => paper?.questions[index];
  bool get isFirst => index == 0;
  bool get isLast => paper != null && index == paper!.questions.length - 1;
  bool get timed => paper?.timed ?? false;
  bool get lastMinute =>
      timed &&
      status == AttemptStatus.inProgress &&
      remaining < const Duration(minutes: 1);

  bool isAnswered(String questionId) =>
      (answers[questionId] ?? '').trim().isNotEmpty;

  int? selectedOption(String questionId) =>
      int.tryParse(answers[questionId] ?? '');

  /// Multi-select: chosen option indexes.
  Set<int> selectedOptions(String questionId) => {
    for (final part in (answers[questionId] ?? '').split(','))
      if (int.tryParse(part) case final int i) i,
  };

  TestAttemptState copyWith({
    AttemptStatus? status,
    TestPaper? paper,
    int? index,
    Map<String, String>? answers,
    Set<String>? flagged,
    Duration? remaining,
    Duration? elapsed,
    bool? timedOut,
    Failure? failure,
  }) => TestAttemptState(
    status: status ?? this.status,
    paper: paper ?? this.paper,
    index: index ?? this.index,
    answers: answers ?? this.answers,
    flagged: flagged ?? this.flagged,
    remaining: remaining ?? this.remaining,
    elapsed: elapsed ?? this.elapsed,
    timedOut: timedOut ?? this.timedOut,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    status,
    paper,
    index,
    answers,
    flagged,
    remaining,
    elapsed,
    timedOut,
    failure,
  ];
}

/// A timed attempt: question navigation, answers, flags and the countdown. When time runs out
/// the attempt is submitted automatically with whatever has been answered.
///
/// Timed sets are started on the server first ([TestRepository.startTimer]); the countdown is
/// then read from the server's `endsAt` (device clock corrected with `serverNow`) on every
/// [tick], so reopening the test or a wrong device clock does not change the time left. Without
/// a server timer (demo data) the countdown runs locally from the paper's time limit.
class TestAttemptCubit extends Cubit<TestAttemptState> {
  TestAttemptCubit(
    this._repository,
    this.testId, {
    this.autoStartTimer = true,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const TestAttemptState());

  final TestRepository _repository;
  final String testId;
  final DateTime Function() _now;

  /// Whether to show the "Checking your answers" screen after submitting.
  bool get liveMarking => _repository.liveMarking;

  /// Tests drive the clock with [tick] instead of a real timer.
  final bool autoStartTimer;
  Timer? _timer;

  /// Server countdown of the current start (null: untimed, or local countdown).
  TestTimer? _serverTimer;

  Future<void> load() async {
    _timer?.cancel();
    _serverTimer = null;
    emit(const TestAttemptState());
    try {
      final paper = await _repository.paper(testId);
      final timer = paper.timed ? await _repository.startTimer(testId) : null;
      if (isClosed) return;
      _serverTimer = timer;
      final now = _now();
      emit(
        TestAttemptState(
          status: AttemptStatus.inProgress,
          paper: paper,
          remaining: timer?.remainingAt(now) ?? paper.timeLimit,
          elapsed: timer?.elapsedAt(now) ?? Duration.zero,
        ),
      );
      if (timer != null && timer.remainingAt(now) == Duration.zero) {
        // Reopened after the time ran out but within the server's grace period.
        _timeUp(now);
        return;
      }
      if (autoStartTimer) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      }
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(TestAttemptState(status: AttemptStatus.failure, failure: failure));
      }
    }
  }

  /// "Start again" after the server refused a late or unstarted submission: a new start with
  /// a fresh countdown and no answers.
  Future<void> restart() => load();

  void _timeUp(DateTime now) {
    final timer = _serverTimer;
    emit(
      state.copyWith(
        remaining: Duration.zero,
        elapsed: timer?.elapsedAt(now) ?? state.elapsed,
        timedOut: true,
      ),
    );
    submit();
  }

  /// Advances the clock; a timed attempt submits at zero. With a server timer the time left
  /// is recomputed from the clock, otherwise one second is counted.
  void tick() {
    if (state.status != AttemptStatus.inProgress) return;
    final server = _serverTimer;
    if (server != null) {
      final now = _now();
      final left = server.remainingAt(now);
      if (left == Duration.zero) {
        _timeUp(now);
      } else {
        emit(state.copyWith(remaining: left, elapsed: server.elapsedAt(now)));
      }
      return;
    }
    final elapsed = state.elapsed + const Duration(seconds: 1);
    if (!state.timed) {
      emit(state.copyWith(elapsed: elapsed));
      return;
    }
    final next = state.remaining - const Duration(seconds: 1);
    if (next <= Duration.zero) {
      emit(
        state.copyWith(
          remaining: Duration.zero,
          elapsed: elapsed,
          timedOut: true,
        ),
      );
      submit();
    } else {
      emit(state.copyWith(remaining: next, elapsed: elapsed));
    }
  }

  void chooseOption(int option) {
    final q = state.question;
    if (q == null || state.status != AttemptStatus.inProgress) return;
    emit(state.copyWith(answers: {...state.answers, q.id: '$option'}));
  }

  /// Multi-select: adds or removes an option.
  void toggleOption(int option) {
    final q = state.question;
    if (q == null || state.status != AttemptStatus.inProgress) return;
    final chosen = state.selectedOptions(q.id);
    if (!chosen.remove(option)) chosen.add(option);
    final sorted = chosen.toList()..sort();
    emit(state.copyWith(answers: {...state.answers, q.id: sorted.join(',')}));
  }

  void writeAnswer(String text) {
    final q = state.question;
    if (q == null || state.status != AttemptStatus.inProgress) return;
    emit(state.copyWith(answers: {...state.answers, q.id: text}));
  }

  void goTo(int index) {
    final count = state.paper?.questions.length ?? 0;
    if (index < 0 || index >= count) return;
    emit(state.copyWith(index: index));
  }

  void next() => goTo(state.index + 1);

  void previous() => goTo(state.index - 1);

  void toggleFlag() {
    final q = state.question;
    if (q == null) return;
    final flagged = {...state.flagged};
    if (!flagged.remove(q.id)) flagged.add(q.id);
    emit(state.copyWith(flagged: flagged));
  }

  Future<void> submit() async {
    final paper = state.paper;
    if (paper == null || state.status != AttemptStatus.inProgress) return;
    _timer?.cancel();
    emit(state.copyWith(status: AttemptStatus.submitting));
    try {
      await _repository.submit(
        TestSubmission(
          testId: testId,
          answers: state.answers,
          flagged: state.flagged,
          timeTaken: switch (_serverTimer) {
            final TestTimer t => t.elapsedAt(_now()),
            null when paper.timed => paper.timeLimit - state.remaining,
            null => state.elapsed,
          },
          timedOut: state.timedOut,
        ),
      );
      if (!isClosed) emit(state.copyWith(status: AttemptStatus.submitted));
    } on Failure catch (failure) {
      if (isClosed) return;
      if (isTimerRefusal(failure)) {
        // The server no longer accepts this start; answers cannot be sent. Offer a new start.
        _serverTimer = null;
        emit(state.copyWith(status: AttemptStatus.expired, failure: failure));
        return;
      }
      emit(state.copyWith(status: AttemptStatus.inProgress, failure: failure));
      // Keep counting so a failed send (e.g. no network) can be retried before time is up.
      if (autoStartTimer && !state.timedOut) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      }
    }
  }

  /// 409 `TEST_TIME_UP` / `TEST_NOT_STARTED` from a timed submission.
  static bool isTimerRefusal(Failure failure) =>
      failure.code == TestRepository.timeUpCode ||
      failure.code == TestRepository.notStartedCode;

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
