import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';

enum StudentInputError { studentId, pin }

class StudentLoginState extends Equatable {
  const StudentLoginState({
    this.busy = false,
    this.inputError,
    this.failure,
    this.session,
  });

  final bool busy;
  final StudentInputError? inputError;
  final Failure? failure;
  final AuthSession? session;

  @override
  List<Object?> get props => [busy, inputError, failure, session];
}

class StudentLoginCubit extends Cubit<StudentLoginState> {
  StudentLoginCubit(this._login) : super(const StudentLoginState());

  final StudentPinLogin _login;

  static final _pin = RegExp(r'^\d{4,6}$');

  Future<void> submit({required String studentId, required String pin}) async {
    final id = studentId.trim();
    if (id.isEmpty) {
      emit(const StudentLoginState(inputError: StudentInputError.studentId));
      return;
    }
    if (!_pin.hasMatch(pin)) {
      emit(const StudentLoginState(inputError: StudentInputError.pin));
      return;
    }
    emit(const StudentLoginState(busy: true));
    try {
      emit(
        StudentLoginState(
          session: await _login(studentId: id, pin: pin),
        ),
      );
    } on Failure catch (failure) {
      emit(StudentLoginState(failure: failure));
    }
  }
}
