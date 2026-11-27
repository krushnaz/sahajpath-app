import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

enum StudentsStatus { loading, loaded, failure }

class StudentsState extends Equatable {
  const StudentsState({
    this.status = StudentsStatus.loading,
    this.students = const [],
    this.failure,
  });

  final StudentsStatus status;
  final List<Student> students;
  final Failure? failure;

  @override
  List<Object?> get props => [status, students, failure];
}

/// The parent's child profiles.
class StudentsCubit extends Cubit<StudentsState> {
  StudentsCubit(this._listStudents) : super(const StudentsState());

  final ListStudents _listStudents;

  Future<void> load() async {
    emit(const StudentsState());
    try {
      emit(
        StudentsState(
          status: StudentsStatus.loaded,
          students: await _listStudents(),
        ),
      );
    } on Failure catch (failure) {
      emit(StudentsState(status: StudentsStatus.failure, failure: failure));
    }
  }
}
