import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

enum EditStudentStatus { loading, loadFailed, ready, saving, saved }

/// Edit form for a child profile: name, school, board → class, medium and interests.
class EditStudentState extends Equatable {
  const EditStudentState({
    this.status = EditStudentStatus.loading,
    this.original,
    this.name = '',
    this.gender,
    this.school = '',
    this.board,
    this.grade,
    this.language = 'en',
    this.interests = const {},
    this.dailyGoalMinutes,
    this.nameInvalid = false,
    this.failure,
  });

  final EditStudentStatus status;

  /// The profile as loaded (also the result after a successful save).
  final Student? original;
  final String name;
  final Gender? gender;
  final String school;
  final String? board;
  final int? grade;
  final String language;
  final Set<String> interests;

  /// Daily goal in minutes (5-240); null = the app default.
  final int? dailyGoalMinutes;
  final bool nameInvalid;

  /// Load or save error, shown once.
  final Failure? failure;

  static const minName = 2;
  static const maxName = 40;
  static const maxSchool = 120;
  static const minGoal = 5;
  static const maxGoal = 240;

  String get trimmedName => name.trim();
  String get trimmedSchool => school.trim();
  bool get busy => status == EditStudentStatus.saving;

  /// Board and class are both chosen and the name is not blank.
  bool get canSave =>
      status == EditStudentStatus.ready &&
      trimmedName.isNotEmpty &&
      board != null &&
      grade != null;

  /// Only the fields that differ from [original].
  StudentUpdate get changes {
    final o = original!;
    final boardChanged = board != o.board;
    final sortedInterests = interests.toList()..sort();
    final originalInterests = [...o.interests]..sort();
    return StudentUpdate(
      name: trimmedName == o.name ? null : trimmedName,
      gender: gender == o.gender ? null : gender,
      board: boardChanged ? board : null,
      grade: boardChanged || grade != o.grade ? grade : null,
      language: language == o.language ? null : language,
      school: trimmedSchool == (o.school ?? '') ? null : trimmedSchool,
      interests: _sameList(sortedInterests, originalInterests)
          ? null
          : sortedInterests,
      dailyGoalMinutes: dailyGoalMinutes != o.dailyGoalMinutes
          ? dailyGoalMinutes
          : null,
      clearDailyGoal: dailyGoalMinutes == null && o.dailyGoalMinutes != null,
    );
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  EditStudentState copyWith({
    EditStudentStatus? status,
    Student? original,
    String? name,
    Gender? gender,
    String? school,
    String? board,
    int? grade,
    bool clearGrade = false,
    String? language,
    Set<String>? interests,
    int? dailyGoalMinutes,
    bool clearDailyGoal = false,
    bool? nameInvalid,
    Failure? failure,
  }) => EditStudentState(
    status: status ?? this.status,
    original: original ?? this.original,
    name: name ?? this.name,
    gender: gender ?? this.gender,
    school: school ?? this.school,
    board: board ?? this.board,
    grade: clearGrade ? null : (grade ?? this.grade),
    language: language ?? this.language,
    interests: interests ?? this.interests,
    dailyGoalMinutes: clearDailyGoal
        ? null
        : (dailyGoalMinutes ?? this.dailyGoalMinutes),
    nameInvalid: nameInvalid ?? false,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    status,
    original,
    name,
    gender,
    school,
    board,
    grade,
    language,
    interests,
    dailyGoalMinutes,
    nameInvalid,
    failure,
  ];
}

/// Loads a child profile, edits it and saves the changes with `PATCH /students/:id`.
/// After saving, the active child (if it is this one) is refreshed so every screen shows the
/// new name, class and board.
class EditStudentCubit extends Cubit<EditStudentState> {
  EditStudentCubit({
    required this._loadStudent,
    required this._updateStudent,
    required this._activeStudent,
  }) : super(const EditStudentState());

  final Future<Student> Function() _loadStudent;
  final UpdateStudent _updateStudent;
  final ActiveStudentCubit _activeStudent;

  Future<void> load() async {
    emit(const EditStudentState());
    try {
      final student = await _loadStudent();
      if (isClosed) return;
      emit(
        EditStudentState(
          status: EditStudentStatus.ready,
          original: student,
          name: student.name,
          gender: student.gender,
          school: student.school ?? '',
          board: student.board,
          grade: student.grade,
          language: student.language,
          interests: student.interests.toSet(),
          dailyGoalMinutes: student.dailyGoalMinutes,
        ),
      );
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(
          EditStudentState(
            status: EditStudentStatus.loadFailed,
            failure: failure,
          ),
        );
      }
    }
  }

  void setName(String value) => emit(state.copyWith(name: value));
  void setGender(Gender value) => emit(state.copyWith(gender: value));
  void setSchool(String value) => emit(state.copyWith(school: value));
  void setLanguage(String code) => emit(state.copyWith(language: code));
  void setGrade(int grade) => emit(state.copyWith(grade: grade));

  /// A different board clears the class: each board offers its own classes.
  void setBoard(String code) {
    if (code == state.board) return;
    emit(state.copyWith(board: code, clearGrade: true));
  }

  /// Sets the daily goal (clamped to 5-240) or, with null, goes back to the app default.
  void setDailyGoal(int? minutes) => emit(
    minutes == null
        ? state.copyWith(clearDailyGoal: true)
        : state.copyWith(
            dailyGoalMinutes: minutes.clamp(
              EditStudentState.minGoal,
              EditStudentState.maxGoal,
            ),
          ),
  );

  void toggleInterest(String label) {
    final next = {...state.interests};
    if (!next.remove(label)) next.add(label);
    emit(state.copyWith(interests: next));
  }

  Future<void> save() async {
    if (!state.canSave) return;
    final length = state.trimmedName.length;
    if (length < EditStudentState.minName ||
        length > EditStudentState.maxName) {
      emit(state.copyWith(nameInvalid: true));
      return;
    }
    final original = state.original!;
    final changes = state.changes;
    if (changes.isEmpty) {
      emit(state.copyWith(status: EditStudentStatus.saved));
      return;
    }
    emit(state.copyWith(status: EditStudentStatus.saving));
    try {
      final updated = await _updateStudent(original.id, changes);
      if (_activeStudent.state?.id == updated.id) {
        _activeStudent.select(updated);
      }
      if (!isClosed) {
        emit(
          state.copyWith(status: EditStudentStatus.saved, original: updated),
        );
      }
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(status: EditStudentStatus.ready, failure: failure));
      }
    }
  }
}
