import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';

enum AttemptStatus { loading, inProgress, submitting, submitted, failure }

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
class TestAttemptCubit extends Cubit<TestAttemptState> {
  TestAttemptCubit(this._repository, this.testId, {this.autoStartTimer = true})
    : super(const TestAttemptState());

  final TestRepository _repository;
  final String testId;

  /// Whether to show the "Checking your answers" screen after submitting.
  bool get liveMarking => _repository.liveMarking;

  /// Tests drive the clock with [tick] instead of a real timer.
  final bool autoStartTimer;
  Timer? _timer;

  Future<void> load() async {
    emit(const TestAttemptState());
    try {
      final paper = await _repository.paper(testId);
      if (isClosed) return;
      emit(
        TestAttemptState(
          status: AttemptStatus.inProgress,
          paper: paper,
          remaining: paper.timeLimit,
        ),
      );
      if (autoStartTimer) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      }
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(TestAttemptState(status: AttemptStatus.failure, failure: failure));
      }
    }
  }

  /// Advances the clock by one second; a timed attempt submits at zero.
  void tick() {
    if (state.status != AttemptStatus.inProgress) return;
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
          timeTaken: paper.timed
              ? paper.timeLimit - state.remaining
              : state.elapsed,
          timedOut: state.timedOut,
        ),
      );
      if (!isClosed) emit(state.copyWith(status: AttemptStatus.submitted));
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(
          state.copyWith(status: AttemptStatus.inProgress, failure: failure),
        );
      }
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
