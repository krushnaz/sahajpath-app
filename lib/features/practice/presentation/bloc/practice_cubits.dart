import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';

/// Practice tab.
class PracticeCubit extends LoadCubit<PracticeOverview> {
  PracticeCubit(this._repository);

  final PracticeRepository _repository;

  @override
  Future<PracticeOverview> fetch() => _repository.overview();
}

/// Test intro ("Reflection quiz", 10 questions, 15 min).
class TestIntroCubit extends LoadCubit<TestPaper> {
  TestIntroCubit(this._repository, this.testId);

  final TestRepository _repository;
  final String testId;

  @override
  Future<TestPaper> fetch() => _repository.paper(testId);
}

/// Test result after marking.
class TestResultCubit extends LoadCubit<TestResult> {
  TestResultCubit(this._repository, this.testId);

  final TestRepository _repository;
  final String testId;

  @override
  Future<TestResult> fetch() => _repository.result(testId);
}

/// One marked answer.
class AnswerReviewCubit extends LoadCubit<AnswerReview> {
  AnswerReviewCubit(this._repository, this.testId, this.questionId);

  final TestRepository _repository;
  final String testId;
  final String questionId;

  @override
  Future<AnswerReview> fetch() => _repository.review(testId, questionId);
}

// ── Checking (marking in progress) ────────────────────────────────────────────

class CheckingState extends Equatable {
  const CheckingState({this.progress, this.failure});

  final MarkingProgress? progress;
  final Failure? failure;

  bool get done => progress?.done ?? false;

  @override
  List<Object?> get props => [progress, failure];
}

/// Follows the backend's marking progress for a submitted test.
class CheckingCubit extends Cubit<CheckingState> {
  CheckingCubit(this._repository, this.testId) : super(const CheckingState());

  final TestRepository _repository;
  final String testId;
  StreamSubscription<MarkingProgress>? _subscription;

  void start() {
    _subscription?.cancel();
    emit(const CheckingState());
    _subscription = _repository
        .marking(testId)
        .listen(
          (progress) => emit(CheckingState(progress: progress)),
          onError: (Object error) => emit(
            CheckingState(
              progress: state.progress,
              failure: error is Failure ? error : const Failure.unknown(),
            ),
          ),
        );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
