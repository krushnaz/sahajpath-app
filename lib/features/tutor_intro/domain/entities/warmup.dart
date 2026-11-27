import 'package:equatable/equatable.dart';

/// One subject block of the first warm-up ("Maths · 5 questions · ~2 min").
class WarmupSubject extends Equatable {
  const WarmupSubject({
    required this.id,
    required this.name,
    required this.questionCount,
    required this.minutes,
  });

  final String id;
  final String name;
  final int questionCount;
  final int minutes;

  @override
  List<Object?> get props => [id, name, questionCount, minutes];
}

/// A multiple-choice warm-up question. [personalisedFor] names the interest the question was
/// written around ("cricket"), so the screen can say "Because you love cricket".
class WarmupQuestion extends Equatable {
  const WarmupQuestion({
    required this.id,
    required this.subject,
    required this.topic,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.personalisedFor,
  });

  final String id;
  final String subject;
  final String topic;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String? personalisedFor;

  @override
  List<Object?> get props => [
    id,
    subject,
    topic,
    prompt,
    options,
    correctIndex,
    explanation,
    personalisedFor,
  ];
}

enum SubjectLevel { improving, practising, needsSupport }

/// Where the tutor will start in one subject, derived from the warm-up.
class SubjectStartingPoint extends Equatable {
  const SubjectStartingPoint({
    required this.subject,
    required this.percent,
    required this.note,
    required this.level,
  });

  final String subject;

  /// 0..1
  final double percent;

  /// "Work on: Decimals", "Focus: Light", "Strong: Grammar".
  final String note;
  final SubjectLevel level;

  @override
  List<Object?> get props => [subject, percent, note, level];
}

class StartingPoint extends Equatable {
  const StartingPoint({
    required this.subjects,
    required this.planLessons,
    required this.planPractice,
    required this.planMinutes,
  });

  final List<SubjectStartingPoint> subjects;
  final int planLessons;
  final int planPractice;
  final int planMinutes;

  @override
  List<Object?> get props => [subjects, planLessons, planPractice, planMinutes];
}
