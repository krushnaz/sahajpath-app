import 'dart:math' as math;

import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';

/// Child Home from `GET /students/:id/home` (docs/API_DOCUMENTATION.md, "Learning activity,
/// progress and home"). Mapping notes:
/// - the API has no "today's plan" yet, so the plan is empty (the screen hides it);
/// - `continueLearning` names a chapter/topic (and a lesson when one was watched);
/// - subject progress is chapter completion (≥ 60% on a chapter set), falling back to the
///   average score when the subject has no chapters;
/// - notifications are not part of the contract (0).
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._api);

  final ApiClient _api;

  static const _tones = [
    SubjectTone.blue,
    SubjectTone.yellow,
    SubjectTone.green,
    SubjectTone.orange,
  ];

  @override
  Future<HomeOverview> overview(String studentId) async =>
      parse(await _api.get('/students/${Uri.encodeComponent(studentId)}/home'));

  /// Maps the response (public for unit tests).
  static HomeOverview parse(Object? body) {
    final data = Json.map(body);
    final today = Json.integer(data, 'todayMinutes', 0);
    final goal = Json.intOrNull(data, 'dailyGoalMinutes');
    final subjects = Json.list(data['subjects']);
    return HomeOverview(
      streakDays: Json.integer(data, 'streakDays', 0),
      unreadNotifications: 0,
      todayMinutes: today,
      dailyGoalMinutes: goal,
      plan: TodayPlan(
        items: const [],
        minutesLeft: goal == null ? 0 : math.max(0, goal - today),
        goalHours: 0,
      ),
      continueLesson: _continue(Json.mapOrNull(data['continueLearning'])),
      subjects: [
        for (var i = 0; i < subjects.length; i++)
          subjectProgress(subjects[i], _tones[i % _tones.length]),
      ],
      suggestedPractice: [
        for (final s in Json.list(data['suggestedPractice']))
          SuggestedPractice(
            testId: Json.str(s, 'id'),
            title: Json.str(s, 'title'),
            subject: Json.refName(s['subject']),
            questionCount: Json.integer(s, 'questionCount', 0),
            minutes: Json.integer(s, 'durationMinutes', 0),
          ),
      ],
    );
  }

  static ContinueLesson? _continue(Map<String, dynamic>? c) {
    if (c == null) return null;
    final topic = Json.refName(c['topic']);
    final chapter = Json.refName(c['chapter']);
    return ContinueLesson(
      lessonId: Json.strOrNull(c, 'lessonId'),
      title: topic.isNotEmpty ? topic : chapter,
      subject: Json.refName(c['subject']),
      subjectId: Json.refId(c['subject']),
      chapterId: Json.refId(c['chapter']),
      detail: topic.isNotEmpty ? chapter : null,
    );
  }

  /// One `Progress.subjects` entry (shared with the home subjects list).
  static SubjectProgress subjectProgress(
    Map<String, dynamic> s,
    SubjectTone tone,
  ) {
    final done = Json.integer(s, 'completedChapters', 0);
    final total = Json.integer(s, 'totalChapters', 0);
    final mastery = Json.intOrNull(s, 'masteryPercent');
    return SubjectProgress(
      id: Json.str(s, 'id'),
      name: Json.str(s, 'name'),
      progress: total > 0 ? done / total : (mastery ?? 0) / 100,
      tone: tone,
      chaptersDone: done,
      chaptersTotal: total,
    );
  }
}
