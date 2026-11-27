import 'package:equatable/equatable.dart';

/// How the child feels about a subject. Tough subjects get extra practice.
enum SubjectFeeling { none, love, tough }

/// Preferred study slot; also sets the daily reminder time.
enum StudyTime {
  morning(hour: 7),
  afternoon(hour: 16),
  evening(hour: 18);

  const StudyTime({required this.hour});

  /// Reminder hour (24h). Assumed defaults until product confirms them.
  final int hour;
}

/// Learning preferences collected in child setup that are not part of the core profile
/// (`NewStudent`): teaching medium, subject feelings, daily goal and reminder.
class LearningPreferences extends Equatable {
  const LearningPreferences({
    required this.medium,
    required this.subjectFeelings,
    required this.dailyGoalMinutes,
    required this.bestTime,
    required this.reminderEnabled,
  });

  /// Medium of study code: `en`, `hi`, `bn` or `other`.
  final String medium;

  /// Subject code → feeling. Subjects left as [SubjectFeeling.none] are omitted.
  final Map<String, SubjectFeeling> subjectFeelings;
  final int dailyGoalMinutes;
  final StudyTime bestTime;
  final bool reminderEnabled;

  /// Hours per month at the daily goal (30-day month), e.g. 180 min/day → 90 hrs.
  int get monthlyHours => dailyGoalMinutes * 30 ~/ 60;

  @override
  List<Object?> get props => [
    medium,
    subjectFeelings,
    dailyGoalMinutes,
    bestTime,
    reminderEnabled,
  ];
}
