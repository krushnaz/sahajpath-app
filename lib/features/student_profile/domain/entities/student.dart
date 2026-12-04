import 'package:equatable/equatable.dart';

/// Optional child gender chosen by the parent; picks the default avatar. [other] = prefer not
/// to say (initials avatar). Wire values are the backend's MALE / FEMALE / OTHER.
enum Gender {
  male('MALE'),
  female('FEMALE'),
  other('OTHER');

  const Gender(this.wire);

  final String wire;

  static Gender? fromWire(Object? value) {
    for (final g in values) {
      if (g.wire == value) return g;
    }
    return null;
  }
}

class Student extends Equatable {
  const Student({
    required this.id,
    required this.name,
    required this.board,
    required this.grade,
    required this.language,
    this.interests = const [],
    this.gender,
    this.hasPin = false,
    this.school,
    this.dailyGoalMinutes,
    this.deletionRequestedAt,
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

  /// Null when the parent did not say.
  final Gender? gender;

  /// Whether the parent has set the child's 4-digit PIN (required to open the child app).
  final bool hasPin;

  /// School name; null when not given.
  final String? school;

  /// Parent-set daily study goal (5-240 min); null = the app default.
  final int? dailyGoalMinutes;

  /// When the parent asked to delete this child's data (ACC-07, `GET /students`); null when no
  /// deletion is pending. The data is removed after the cancel window (7 days by default).
  final DateTime? deletionRequestedAt;

  Student copyWith({
    String? name,
    String? board,
    int? grade,
    String? language,
    List<String>? interests,
    Gender? gender,
    bool clearGender = false,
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
    gender: clearGender ? null : (gender ?? this.gender),
    hasPin: hasPin ?? this.hasPin,
    school: clearSchool ? null : (school ?? this.school),
    dailyGoalMinutes: clearDailyGoal
        ? null
        : (dailyGoalMinutes ?? this.dailyGoalMinutes),
    deletionRequestedAt: deletionRequestedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    board,
    grade,
    language,
    interests,
    gender,
    hasPin,
    school,
    dailyGoalMinutes,
    deletionRequestedAt,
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
    this.gender,
  });

  final String name;
  final String board;
  final int grade;
  final String language;
  final List<String> interests;
  final Gender? gender;

  @override
  List<Object?> get props => [name, board, grade, language, interests, gender];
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
    this.gender,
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
  final Gender? gender;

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
      gender == null &&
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
    gender,
    dailyGoalMinutes,
    clearDailyGoal,
  ];
}
