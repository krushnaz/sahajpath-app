import 'dart:math' as math;

import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/notifications/data/notification_inbox_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';

/// Child Home from `GET /students/:id/home`, plus `GET /plan/today` (today's plan) and
/// `GET /next` (up next) (docs/API_DOCUMENTATION.md, "Learning activity, progress and home"
/// and "Full Step 2"). Mapping notes:
/// - the plan and up-next calls are best-effort: if either fails, that card is hidden and the
///   rest of Home still renders;
/// - plan items are the tasks still to do (all upcoming); progress is minutes done of the
///   daily goal; reasons are the server's English text (Home copy is English-only today);
/// - `continueLearning` names a chapter/topic (and a lesson when one was watched);
/// - subject progress is chapter completion (≥ 60% on a chapter set), falling back to the
///   average score when the subject has no chapters;
/// - the bell's unread count is the child's inbox `unread` (Full Step 5, best-effort: 0 on
///   failure).
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._api, {NotificationInboxRepository? inbox})
    : _inbox = inbox ?? NotificationInboxRepositoryImpl(_api);

  final ApiClient _api;
  final NotificationInboxRepository _inbox;

  static const _tones = [
    SubjectTone.blue,
    SubjectTone.yellow,
    SubjectTone.green,
    SubjectTone.orange,
  ];

  @override
  Future<HomeOverview> overview(String studentId) async {
    final base = '/students/${Uri.encodeComponent(studentId)}';
    final results = await Future.wait([
      _api.get('$base/home'),
      _optional(() => _api.get('$base/plan/today')),
      _optional(() => _api.get('$base/next')),
      _optional(() async => (await _inbox.list(limit: 1)).unread),
    ]);
    return parse(
      results[0],
      plan: results[1],
      next: results[2],
      unread: results[3] as int? ?? 0,
    );
  }

  static Future<Object?> _optional(Future<Object?> Function() call) async {
    try {
      return await call();
    } on Failure {
      return null;
    }
  }

  /// Maps the responses (public for unit tests).
  static HomeOverview parse(
    Object? body, {
    Object? plan,
    Object? next,
    int unread = 0,
  }) {
    final data = Json.map(body);
    final today = Json.integer(data, 'todayMinutes', 0);
    final goal = Json.intOrNull(data, 'dailyGoalMinutes');
    final subjects = Json.list(data['subjects']);
    return HomeOverview(
      streakDays: Json.integer(data, 'streakDays', 0),
      unreadNotifications: unread,
      todayMinutes: today,
      dailyGoalMinutes: goal,
      plan: plan == null
          ? TodayPlan(
              items: const [],
              minutesLeft: goal == null ? 0 : math.max(0, goal - today),
              goalHours: 0,
            )
          : todayPlan(plan),
      upNext: next == null ? null : upNext(next),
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

  /// `GET /plan/today` → Home plan card.
  static TodayPlan todayPlan(Object? body) {
    final data = Json.map(body);
    final goal = Json.integer(data, 'goalMinutes', 0);
    final done = Json.integer(data, 'doneMinutes', 0);
    return TodayPlan(
      goalMinutes: goal,
      doneMinutes: done,
      minutesLeft: math.max(0, goal - done),
      goalHours: 0,
      items: [
        for (final n in Json.list(data['items']))
          PlanItem(
            kind: Json.strOrNull(n, 'practiceSetId') != null
                ? PlanItemKind.practice
                : PlanItemKind.video,
            title: Json.strOrNull(n, 'topicName') ?? '',
            status: PlanItemStatus.upcoming,
            lessonId: Json.strOrNull(n, 'lessonId'),
            practiceSetId: Json.strOrNull(n, 'practiceSetId'),
            minutes: Json.intOrNull(n, 'minutes'),
            reason: Json.strOrNull(n, 'reason'),
          ),
      ],
    );
  }

  /// `GET /next` → the top suggestion (`next`), or null when there is none.
  static UpNext? upNext(Object? body) {
    final n = Json.mapOrNull(Json.map(body)['next']);
    if (n == null) return null;
    final kind = _kinds[Json.strOrNull(n, 'kind')];
    if (kind == null) return null;
    final lessonId = Json.strOrNull(n, 'lessonId');
    final practiceSetId = Json.strOrNull(n, 'practiceSetId');
    // Nothing to open → nothing to suggest (the server should not send this).
    if (lessonId == null && practiceSetId == null) return null;
    return UpNext(
      kind: kind,
      topic: Json.strOrNull(n, 'topicName') ?? '',
      chapter: Json.strOrNull(n, 'chapterName') ?? '',
      subject: Json.strOrNull(n, 'subjectName') ?? '',
      reason: Json.strOrNull(n, 'reason') ?? '',
      minutes: Json.integer(n, 'minutes', 0),
      lessonId: lessonId,
      practiceSetId: practiceSetId,
    );
  }

  static const _kinds = {
    'REVISION': UpNextKind.revision,
    'REMEDIAL': UpNextKind.remedial,
    'CONTINUE_LESSON': UpNextKind.continueLesson,
    'NEXT_TOPIC': UpNextKind.nextTopic,
  };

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
