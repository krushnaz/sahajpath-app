import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

enum PinStage { enter, confirm }

enum PinStatus { editing, mismatch, saving, saved, failed }

class SetPinState extends Equatable {
  const SetPinState({
    this.stage = PinStage.enter,
    this.first = '',
    this.input = '',
    this.status = PinStatus.editing,
    this.failure,
  });

  final PinStage stage;

  /// The PIN typed in the first stage.
  final String first;

  /// Digits typed in the current stage.
  final String input;
  final PinStatus status;
  final Failure? failure;

  static const length = 4;

  @override
  List<Object?> get props => [stage, first, input, status, failure];
}

/// Parent sets the child's 4-digit PIN: type it, type it again, save.
class SetPinCubit extends Cubit<SetPinState> {
  SetPinCubit({required this.studentId, required this._setPin})
    : super(const SetPinState());

  final String studentId;
  final SetStudentPin _setPin;

  bool get _locked =>
      state.status == PinStatus.saving || state.status == PinStatus.saved;

  void addDigit(String digit) {
    if (_locked || state.input.length >= SetPinState.length) return;
    final input = state.input + digit;
    emit(SetPinState(stage: state.stage, first: state.first, input: input));
    if (input.length == SetPinState.length) _complete(input);
  }

  void backspace() {
    if (_locked || state.input.isEmpty) return;
    emit(
      SetPinState(
        stage: state.stage,
        first: state.first,
        input: state.input.substring(0, state.input.length - 1),
      ),
    );
  }

  /// Returns true when it handled back (confirm → enter); false when the page should leave.
  bool back() {
    if (_locked || state.stage == PinStage.enter) return false;
    emit(const SetPinState());
    return true;
  }

  Future<void> _complete(String pin) async {
    if (state.stage == PinStage.enter) {
      emit(SetPinState(stage: PinStage.confirm, first: pin));
      return;
    }
    if (pin != state.first) {
      emit(
        SetPinState(
          stage: PinStage.confirm,
          first: state.first,
          input: pin,
          status: PinStatus.mismatch,
        ),
      );
      return;
    }
    emit(
      SetPinState(
        stage: PinStage.confirm,
        first: pin,
        input: pin,
        status: PinStatus.saving,
      ),
    );
    try {
      await _setPin(studentId, pin);
      emit(
        SetPinState(
          stage: PinStage.confirm,
          first: pin,
          input: pin,
          status: PinStatus.saved,
        ),
      );
    } on Failure catch (failure) {
      emit(
        SetPinState(
          stage: PinStage.confirm,
          first: pin,
          status: PinStatus.failed,
          failure: failure,
        ),
      );
    }
  }

  /// After a mismatch, clears the confirm input so the child can try again.
  void clearMismatch() {
    if (state.status != PinStatus.mismatch) return;
    emit(SetPinState(stage: PinStage.confirm, first: state.first));
  }
}
