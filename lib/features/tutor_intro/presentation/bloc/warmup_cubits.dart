import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';

/// "A quick warm-up, not a test" subject list.
class WarmupIntroCubit extends LoadCubit<List<WarmupSubject>> {
  WarmupIntroCubit(this._repository, this._child);

  final WarmupRepository _repository;
  final Student _child;

  @override
  Future<List<WarmupSubject>> fetch() => _repository.subjects(_child.id);
}

/// "Aarav's starting point" result.
class StartingPointCubit extends LoadCubit<StartingPoint> {
  StartingPointCubit(this._repository, this._child);

  final WarmupRepository _repository;
  final Student _child;

  @override
  Future<StartingPoint> fetch() => _repository.startingPoint(_child.id);
}

enum QuizStatus { loading, answering, checked, finished, failure }

class WarmupQuizState extends Equatable {
  const WarmupQuizState({
    this.status = QuizStatus.loading,
    this.questions = const [],
    this.index = 0,
    this.selected,
    this.unsure = false,
    this.failure,
  });

  final QuizStatus status;
  final List<WarmupQuestion> questions;
  final int index;

  /// Option the child picked for the current question.
  final int? selected;

  /// True when the child tapped "I'm not sure" (answer revealed without a choice).
  final bool unsure;
  final Failure? failure;

  WarmupQuestion? get question =>
      index < questions.length ? questions[index] : null;
  bool get isCorrect =>
      status == QuizStatus.checked && selected == question?.correctIndex;
  bool get isLast => index == questions.length - 1;

  /// 0..1 progress shown in the top bar (counts the current question as reached).
  double get progress => questions.isEmpty ? 0 : (index + 1) / questions.length;

  WarmupQuizState copyWith({
    QuizStatus? status,
    List<WarmupQuestion>? questions,
    int? index,
    int? Function()? selected,
    bool? unsure,
    Failure? failure,
  }) => WarmupQuizState(
    status: status ?? this.status,
    questions: questions ?? this.questions,
    index: index ?? this.index,
    selected: selected != null ? selected() : this.selected,
    unsure: unsure ?? this.unsure,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    status,
    questions,
    index,
    selected,
    unsure,
    failure,
  ];
}

/// Runs the warm-up: select → Check (or "I'm not sure") → feedback → next … → finished.
class WarmupQuizCubit extends Cubit<WarmupQuizState> {
  WarmupQuizCubit(this._repository, this._child)
    : super(const WarmupQuizState());

  final WarmupRepository _repository;
  final Student _child;

  Future<void> load() async {
    emit(const WarmupQuizState());
    try {
      final questions = await _repository.questions(_child);
      emit(
        WarmupQuizState(
          status: questions.isEmpty
              ? QuizStatus.finished
              : QuizStatus.answering,
          questions: questions,
        ),
      );
    } on Failure catch (failure) {
      emit(WarmupQuizState(status: QuizStatus.failure, failure: failure));
    }
  }

  void select(int option) {
    if (state.status != QuizStatus.answering) return;
    emit(state.copyWith(selected: () => option));
  }

  Future<void> check() async {
    if (state.status != QuizStatus.answering || state.selected == null) return;
    emit(state.copyWith(status: QuizStatus.checked));
    await _record(state.selected);
  }

  Future<void> notSure() async {
    if (state.status != QuizStatus.answering) return;
    emit(
      state.copyWith(
        status: QuizStatus.checked,
        selected: () => null,
        unsure: true,
      ),
    );
    await _record(null);
  }

  void next() {
    if (state.status != QuizStatus.checked) return;
    if (state.isLast) {
      emit(state.copyWith(status: QuizStatus.finished));
    } else {
      emit(
        state.copyWith(
          status: QuizStatus.answering,
          index: state.index + 1,
          selected: () => null,
          unsure: false,
        ),
      );
    }
  }

  Future<void> _record(int? chosen) async {
    try {
      await _repository.recordAnswer(
        studentId: _child.id,
        questionId: state.question!.id,
        chosenIndex: chosen,
      );
    } on Failure {
      // The answer is kept on screen; a failed save must not block the child.
    }
  }
}
