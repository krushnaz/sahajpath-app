import 'package:equatable/equatable.dart';

class Student extends Equatable {
  const Student({
    required this.id,
    required this.name,
    required this.board,
    required this.grade,
    required this.language,
    this.interests = const [],
    this.hasPin = false,
    this.school,
    this.dailyGoalMinutes,
  });

  final String id;
  final String name;

  /// Board code, e.g. `MSBSHSE`, `CBSE`, `ICSE`.
  final String board;

  /// Class 1 to 12.
  final int grade;

  /// BCP-47 teaching language: `en`, `hi`, `mr`.
  final String language;
  final List<String> interests;

  /// Whether the parent has set the child's 4-digit PIN (required to open the child app).
  final bool hasPin;

  /// School name; null when not given.
  final String? school;

  /// Parent-set daily study goal (5-240 min); null = the app default.
  final int? dailyGoalMinutes;

  Student copyWith({
    String? name,
    String? board,
    int? grade,
    String? language,
    List<String>? interests,
    bool? hasPin,
    String? school,
    bool clearSchool = false,
    int? dailyGoalMinutes,
    bool clearDailyGoal = false,
  }) => Student(
    id: id,
    name: name ?? this.name,
    board: board ?? this.board,
    grade: grade ?? this.grade,
    language: language ?? this.language,
    interests: interests ?? this.interests,
    hasPin: hasPin ?? this.hasPin,
    school: clearSchool ? null : (school ?? this.school),
    dailyGoalMinutes: clearDailyGoal
        ? null
        : (dailyGoalMinutes ?? this.dailyGoalMinutes),
  );

  @override
  List<Object?> get props => [
    id,
    name,
    board,
    grade,
    language,
    interests,
    hasPin,
    school,
    dailyGoalMinutes,
  ];
}

/// Data needed to create a child profile (before the server assigns an id).
class NewStudent extends Equatable {
  const NewStudent({
    required this.name,
    required this.board,
    required this.grade,
    required this.language,
    required this.interests,
  });

  final String name;
  final String board;
  final int grade;
  final String language;
  final List<String> interests;

  @override
  List<Object?> get props => [name, board, grade, language, interests];
}

/// Changes to a child profile (`PATCH /students/:id`). Only non-null fields are sent; an
/// empty [school] clears it.
class StudentUpdate extends Equatable {
  const StudentUpdate({
    this.name,
    this.board,
    this.grade,
    this.language,
    this.school,
    this.interests,
    this.dailyGoalMinutes,
    this.clearDailyGoal = false,
  });

  final String? name;

  /// Board code from the Master Admin setup options.
  final String? board;
  final int? grade;
  final String? language;
  final String? school;
  final List<String>? interests;

  /// New daily goal (5-240 min); see [clearDailyGoal] to reset it to the app default.
  final int? dailyGoalMinutes;

  /// Sends `dailyGoalMinutes: null` (back to the app default).
  final bool clearDailyGoal;

  bool get isEmpty =>
      name == null &&
      board == null &&
      grade == null &&
      language == null &&
      school == null &&
      interests == null &&
      dailyGoalMinutes == null &&
      !clearDailyGoal;

  @override
  List<Object?> get props => [
    name,
    board,
    grade,
    language,
    school,
    interests,
    dailyGoalMinutes,
    clearDailyGoal,
  ];
}
