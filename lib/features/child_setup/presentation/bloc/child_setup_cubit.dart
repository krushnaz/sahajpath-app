import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

/// The six setup steps, in order ("Step n of 6"). Board comes before class because the
/// classes offered depend on the chosen board.
enum SetupStep { name, board, grade, interests, subjects, goal }

class ChildSetupState extends Equatable {
  const ChildSetupState({
    this.consentAccepted = false,
    this.step = SetupStep.name,
    this.name = '',
    this.gender,
    this.grade,
    this.board,
    this.medium = 'en',
    this.interests = const {},
    this.subjects = const {},
    this.dailyGoalMinutes,
    this.bestTime = StudyTime.evening,
    this.reminderEnabled = true,
    this.nameInvalid = false,
    this.busy = false,
    this.failure,
    this.created,
    this.preferences,
  });

  final bool consentAccepted;
  final SetupStep step;
  final String name;

  /// Boy, girl or prefer not to say ([Gender.other]); picks the default avatar.
  final Gender? gender;
  final int? grade;

  /// Board code: CBSE, ICSE, STATE, OTHER.
  final String? board;
  final String medium;
  final Set<String> interests;
  final Map<String, SubjectFeeling> subjects;
  final int? dailyGoalMinutes;
  final StudyTime bestTime;
  final bool reminderEnabled;
  final bool nameInvalid;
  final bool busy;
  final Failure? failure;

  /// Set once the profile is created (then the flow moves on to the PIN).
  final Student? created;
  final LearningPreferences? preferences;

  static const stepCount = 6;
  static const minInterests = 3;

  int get stepNumber => step.index + 1;
  String get trimmedName => name.trim();

  /// Whether the current step has what it needs to continue.
  bool get canContinue => switch (step) {
    SetupStep.name => trimmedName.isNotEmpty && gender != null,
    SetupStep.grade => grade != null,
    SetupStep.board => board != null,
    SetupStep.interests => interests.length >= minInterests,
    SetupStep.subjects => true,
    SetupStep.goal => dailyGoalMinutes != null,
  };

  ChildSetupState copyWith({
    bool? consentAccepted,
    SetupStep? step,
    String? name,
    Gender? gender,
    int? grade,
    bool clearGrade = false,
    String? board,
    String? medium,
    Set<String>? interests,
    Map<String, SubjectFeeling>? subjects,
    int? dailyGoalMinutes,
    StudyTime? bestTime,
    bool? reminderEnabled,
    bool? nameInvalid,
    bool? busy,
    Failure? failure,
    Student? created,
    LearningPreferences? preferences,
  }) => ChildSetupState(
    consentAccepted: consentAccepted ?? this.consentAccepted,
    step: step ?? this.step,
    name: name ?? this.name,
    gender: gender ?? this.gender,
    grade: clearGrade ? null : (grade ?? this.grade),
    board: board ?? this.board,
    medium: medium ?? this.medium,
    interests: interests ?? this.interests,
    subjects: subjects ?? this.subjects,
    dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
    bestTime: bestTime ?? this.bestTime,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    nameInvalid: nameInvalid ?? false,
    busy: busy ?? this.busy,
    failure: failure,
    created: created ?? this.created,
    preferences: preferences ?? this.preferences,
  );

  @override
  List<Object?> get props => [
    consentAccepted,
    step,
    name,
    gender,
    grade,
    board,
    medium,
    interests,
    subjects,
    dailyGoalMinutes,
    bestTime,
    reminderEnabled,
    nameInvalid,
    busy,
    failure,
    created,
    preferences,
  ];
}

/// Parent adds a child: consent → six steps → create profile (+ preferences).
/// The PIN and "all set" screens read [ChildSetupState.created].
class ChildSetupCubit extends Cubit<ChildSetupState> {
  ChildSetupCubit({
    required this._createStudent,
    required this._savePreferences,
  }) : super(const ChildSetupState());

  final CreateStudent _createStudent;
  final SaveLearningPreferences _savePreferences;

  static const maxNameLength = 40;

  void acceptConsent(bool accepted) =>
      emit(state.copyWith(consentAccepted: accepted));

  void setName(String value) => emit(state.copyWith(name: value));
  void setGender(Gender gender) => emit(state.copyWith(gender: gender));
  void setGrade(int grade) => emit(state.copyWith(grade: grade));

  /// Changing the board clears the class and subject feelings: each board offers its own
  /// classes and subjects, so an earlier pick may no longer exist.
  void setBoard(String board) {
    if (board == state.board) return;
    emit(state.copyWith(board: board, clearGrade: true, subjects: const {}));
  }

  void setMedium(String medium) => emit(state.copyWith(medium: medium));
  void setDailyGoal(int minutes) =>
      emit(state.copyWith(dailyGoalMinutes: minutes));
  void setBestTime(StudyTime time) => emit(state.copyWith(bestTime: time));
  void setReminder(bool enabled) =>
      emit(state.copyWith(reminderEnabled: enabled));

  void toggleInterest(String interest) {
    final next = {...state.interests};
    if (!next.remove(interest)) next.add(interest);
    emit(state.copyWith(interests: next));
  }

  /// Love and tough are exclusive; tapping the active one clears it.
  void toggleSubject(String subject, SubjectFeeling feeling) {
    final next = {...state.subjects};
    if (next[subject] == feeling) {
      next.remove(subject);
    } else {
      next[subject] = feeling;
    }
    emit(state.copyWith(subjects: next));
  }

  /// Validates the current step and moves forward. On the last step, creates the profile.
  Future<void> next() async {
    if (state.busy) return;
    if (state.step == SetupStep.name) {
      final length = state.trimmedName.length;
      if (length < 2 || length > maxNameLength) {
        emit(state.copyWith(nameInvalid: true));
        return;
      }
    }
    if (!state.canContinue) return;
    if (state.step == SetupStep.goal) {
      await _submit();
    } else {
      emit(state.copyWith(step: SetupStep.values[state.step.index + 1]));
    }
  }

  /// Returns true if it moved to the previous step; false on step 1 (the page pops).
  bool back() {
    if (state.step == SetupStep.name) return false;
    emit(state.copyWith(step: SetupStep.values[state.step.index - 1]));
    return true;
  }

  Future<void> _submit() async {
    if (!state.consentAccepted) {
      emit(
        state.copyWith(
          failure: const Failure(
            code: 'CONSENT_REQUIRED',
            message: 'Parent consent is needed before adding a child.',
          ),
        ),
      );
      return;
    }
    emit(state.copyWith(busy: true));
    try {
      final student = await _createStudent(
        NewStudent(
          name: state.trimmedName,
          board: state.board!,
          grade: state.grade!,
          language: state.medium,
          interests: state.interests.toList()..sort(),
          gender: state.gender,
        ),
        consentVersion: AppConfig.consentVersion,
      );
      final preferences = LearningPreferences(
        medium: state.medium,
        subjectFeelings: Map.unmodifiable(state.subjects),
        dailyGoalMinutes: state.dailyGoalMinutes!,
        bestTime: state.bestTime,
        reminderEnabled: state.reminderEnabled,
      );
      await _savePreferences(student.id, preferences);
      emit(
        state.copyWith(busy: false, created: student, preferences: preferences),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(busy: false, failure: failure));
    }
  }

  /// "Add another child": keeps the consent, clears everything else.
  void startAnother() =>
      emit(ChildSetupState(consentAccepted: state.consentAccepted));
}
