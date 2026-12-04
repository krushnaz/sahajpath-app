import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

abstract final class StudentModel {
  static Student fromJson(Map<String, dynamic> json) => Student(
    id: json['id'] as String,
    name: json['name'] as String,
    board: json['board'] as String,
    grade: (json['grade'] as num).toInt(),
    language: json['language'] as String,
    interests: ((json['interests'] as List<dynamic>?) ?? const [])
        .cast<String>(),
    gender: Gender.fromWire(json['gender']),
    hasPin: json['hasPin'] as bool? ?? false,
    school: json['school'] as String?,
    dailyGoalMinutes: (json['dailyGoalMinutes'] as num?)?.toInt(),
    deletionRequestedAt: DateTime.tryParse(
      json['deletionRequestedAt'] as String? ?? '',
    )?.toLocal(),
  );

  static Map<String, dynamic> toJson(Student student) => {
    'id': student.id,
    'name': student.name,
    'board': student.board,
    'grade': student.grade,
    'language': student.language,
    'interests': student.interests,
    if (student.gender != null) 'gender': student.gender!.wire,
    'hasPin': student.hasPin,
    if (student.school != null) 'school': student.school,
    if (student.dailyGoalMinutes != null)
      'dailyGoalMinutes': student.dailyGoalMinutes,
    if (student.deletionRequestedAt != null)
      'deletionRequestedAt': student.deletionRequestedAt!
          .toUtc()
          .toIso8601String(),
  };

  static Map<String, dynamic> newToJson(NewStudent student) => {
    'name': student.name,
    'board': student.board,
    'grade': student.grade,
    'language': student.language,
    'interests': student.interests,
    if (student.gender != null) 'gender': student.gender!.wire,
  };

  /// `PATCH /students/:id` body: only the fields being changed. The board is sent as its code
  /// (`board`), which the backend accepts as an alternative to the curriculum `boardId`.
  static Map<String, dynamic> updateToJson(StudentUpdate update) => {
    if (update.name != null) 'name': update.name,
    if (update.board != null) 'board': update.board,
    if (update.grade != null) 'grade': update.grade,
    if (update.language != null) 'language': update.language,
    if (update.school != null) 'school': update.school,
    if (update.interests != null) 'interests': update.interests,
    if (update.gender != null) 'gender': update.gender!.wire,
    if (update.dailyGoalMinutes != null)
      'dailyGoalMinutes': update.dailyGoalMinutes
    else if (update.clearDailyGoal)
      'dailyGoalMinutes': null,
  };
}
