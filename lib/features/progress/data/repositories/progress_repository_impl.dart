import 'dart:math' as math;

import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';

/// Progress for the active child (docs/API_DOCUMENTATION.md, "Learning activity, progress and
/// home" and "Full Step 2 — learning intelligence"):
/// - overview = `GET /progress` + `GET /study-time` (monthly goal card) + `GET /mastery`
///   (touched topics, for subject levels). The two Step 2 calls are best-effort: if either
///   fails the card is hidden / levels stay as before, and the tab still renders;
/// - subject `percent` is still the average test score (0 before any attempt);
/// - concepts = `GET /mastery?subjectId=` (every topic of the subject, grouped by chapter);
/// - today's plan = `GET /plan/today` (tasks still to do, within today's minutes left).
class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this._api, this._studentId, {String Function()? classLabel})
    : _classLabel = classLabel ?? (() => '');

  final ApiClient _api;
  final String? Function() _studentId;
  final String Function() _classLabel;

  String get _id {
    final id = _studentId();
    if (id == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'No child is selected.');
    }
    return Uri.encodeComponent(id);
  }

  @override
  Future<ProgressOverview> overview() async {
    final id = _id;
    final results = await Future.wait([
      _api.get('/students/$id/progress'),
      _optional(() => _api.get('/students/$id/study-time')),
      _optional(() => _api.get('/students/$id/mastery')),
    ]);
    return parse(results[0], studyTime: results[1], mastery: results[2]);
  }

  /// A Step 2 call that must not break the overview when it fails.
  static Future<Object?> _optional(Future<Object?> Function() call) async {
    try {
      return await call();
    } on Failure {
      return null;
    }
  }

  @override
  Future<SubjectConcepts> concepts(String subjectId) async => parseConcepts(
    await _api.get(
      '/students/$_id/mastery',
      query: {'subjectId': subjectId},
    ),
    subjectId: subjectId,
    classLabel: _classLabel(),
  );

  @override
  Future<TodayPlan> todayPlan() async =>
      parsePlan(await _api.get('/students/$_id/plan/today'));

  /// Maps `GET /progress`, optionally merged with `GET /study-time` and `GET /mastery`
  /// (public for unit tests).
  static ProgressOverview parse(
    Object? body, {
    Object? studyTime,
    Object? mastery,
  }) {
    final data = Json.map(body);
    final today = data['today'] as String?;
    final time = studyTime == null ? null : Json.map(studyTime);
    final goalMinutes = time == null ? 0 : Json.integer(time, 'goalMinutes', 0);
    final levels = mastery == null ? null : subjectLevels(mastery);
    return ProgressOverview(
      streakDays: Json.integer(data, 'streakDays', 0),
      goalMonth: time == null ? '' : monthName(Json.strOrNull(time, 'month')),
      // goalHours 0 hides the goal card (no study-time response, or no goal).
      goalHours: (goalMinutes / 60).round(),
      doneHours: time == null ? 0 : Json.integer(time, 'doneMinutes', 0) ~/ 60,
      dailyPaceMinutes: time == null
          ? 0
          : Json.integer(time, 'dailyPaceMinutes', 0),
      onTrack: time == null || Json.boolean(time, 'onTrack', true),
      week: [
        for (final d in Json.list(data['weekly']))
          DayStudy(
            label: '',
            minutes: Json.integer(d, 'minutes', 0),
            date: DateTime.tryParse(Json.str(d, 'date')),
            isToday: d['date'] == today,
          ),
      ],
      weekTotal: Duration(minutes: Json.integer(data, 'minutesThisWeek', 0)),
      totalMinutes: Json.integer(data, 'totalMinutes', 0),
      averageScore: Json.intOrNull(data, 'averageScore'),
      subjects: [
        for (final s in Json.list(data['subjects']))
          SubjectProgress(
            id: Json.str(s, 'id'),
            name: Json.str(s, 'name'),
            percent: Json.intOrNull(s, 'masteryPercent') ?? 0,
            level: _subjectLevel(s, levels),
            chaptersDone: Json.intOrNull(s, 'completedChapters'),
            chaptersTotal: Json.intOrNull(s, 'totalChapters'),
            minutes: Json.intOrNull(s, 'minutes'),
          ),
      ],
      strongConcepts: Json.list(data['strongConcepts']).map(concept).toList(),
      weakConcepts: Json.list(data['weakConcepts']).map(concept).toList(),
      recentTests: Json.list(data['recentAttempts']).map(recentTest).toList(),
    );
  }

  static MasteryLevel? _subjectLevel(
    Map<String, dynamic> s,
    Map<String, MasteryLevel>? levels,
  ) {
    final id = Json.str(s, 'id');
    final fromMastery = levels?[id];
    if (fromMastery != null) return fromMastery;
    // No touched topic in this subject (or no mastery response): only "not started" is known.
    if (levels != null) return MasteryLevel.notStarted;
    return Json.integer(s, 'attemptsCount', 0) == 0
        ? MasteryLevel.notStarted
        : null;
  }

  /// Subject id → level from a `MasteryOverview` of touched topics (see [subjectLevel]).
  static Map<String, MasteryLevel> subjectLevels(Object? mastery) {
    final bySubject = <String, List<MasteryLevel>>{};
    for (final t in Json.list(Json.map(mastery)['topics'])) {
      final subjectId = Json.strOrNull(t, 'subjectId');
      if (subjectId == null) continue;
      (bySubject[subjectId] ??= []).add(masteryLevel(t['state']));
    }
    return {
      for (final e in bySubject.entries) e.key: subjectLevel(e.value),
    };
  }

  /// Weakest first; used to break ties in [subjectLevel].
  static const _weakestFirst = [
    MasteryLevel.needsSupport,
    MasteryLevel.notStarted,
    MasteryLevel.learning,
    MasteryLevel.practising,
    MasteryLevel.improving,
    MasteryLevel.mastered,
  ];

  /// Subject level rule: the most common state among the subject's *touched* topics
  /// (untouched NOT_STARTED topics are ignored, so one lesson doesn't read as "Not started");
  /// a tie goes to the weaker state, so the badge never overstates. No touched topics →
  /// [MasteryLevel.notStarted].
  static MasteryLevel subjectLevel(Iterable<MasteryLevel> topicLevels) {
    final counts = <MasteryLevel, int>{};
    for (final l in topicLevels) {
      if (l == MasteryLevel.notStarted) continue;
      counts[l] = (counts[l] ?? 0) + 1;
    }
    if (counts.isEmpty) return MasteryLevel.notStarted;
    final best = counts.values.reduce(math.max);
    return _weakestFirst.firstWhere((l) => counts[l] == best);
  }

  /// API mastery state → level. Unknown values read as "not started" (never overstated).
  static MasteryLevel masteryLevel(Object? state) =>
      _apiStates[state] ?? MasteryLevel.notStarted;

  /// D5 states, one-to-one with [MasteryLevel].
  static const _apiStates = {
    'MASTERED': MasteryLevel.mastered,
    'IMPROVING': MasteryLevel.improving,
    'PRACTISING': MasteryLevel.practising,
    'LEARNING': MasteryLevel.learning,
    'NEEDS_SUPPORT': MasteryLevel.needsSupport,
    'NOT_STARTED': MasteryLevel.notStarted,
  };

  /// Maps `GET /mastery?subjectId=` to the concepts screen (public for unit tests). Topics
  /// are grouped by chapter in response order.
  static SubjectConcepts parseConcepts(
    Object? body, {
    required String subjectId,
    String classLabel = '',
  }) {
    final data = Json.map(body);
    final topics = Json.list(data['topics']);
    final rawCounts = Json.mapOrNull(data['counts']) ?? const {};
    final chapters = <String, (String, List<Concept>)>{};
    for (final t in topics) {
      final chapterId = Json.strOrNull(t, 'chapterId') ?? '';
      final chapter = chapters[chapterId] ??= (
        Json.strOrNull(t, 'chapterName') ?? '',
        <Concept>[],
      );
      chapter.$2.add(
        Concept(
          name: Json.str(t, 'topicName'),
          note: '',
          level: masteryLevel(t['state']),
          // Before any graded result the score is meaningless (0), so it is not shown.
          percent: Json.integer(t, 'gradedCount', 0) > 0
              ? Json.intOrNull(t, 'score')
              : null,
          revisionDue: Json.boolean(t, 'revisionDue'),
        ),
      );
    }
    return SubjectConcepts(
      subjectId: Json.strOrNull(data, 'subjectId') ?? subjectId,
      subjectName: topics.isEmpty
          ? ''
          : Json.strOrNull(topics.first, 'subjectName') ?? '',
      classLabel: classLabel,
      counts: {
        for (final e in _apiStates.entries)
          e.value: rawCounts[e.key] is num
              ? (rawCounts[e.key] as num).toInt()
              : 0,
      },
      chapters: [
        for (final c in chapters.values)
          ChapterConcepts(title: c.$1, concepts: c.$2),
      ],
    );
  }

  /// Maps `GET /plan/today` (public for unit tests). The API lists only tasks still to do,
  /// so every item is upcoming and progress is minutes done of the daily goal.
  static TodayPlan parsePlan(Object? body) {
    final data = Json.map(body);
    final goal = Json.integer(data, 'goalMinutes', 0);
    final done = Json.integer(data, 'doneMinutes', 0);
    final items = Json.list(data['items']);
    return TodayPlan(
      dateLabel: '',
      date: DateTime.tryParse(Json.strOrNull(data, 'today') ?? ''),
      completed: 0,
      total: items.length,
      percent: goal <= 0 ? 0 : (done * 100 / goal).round().clamp(0, 100),
      minutesLeft: math.max(0, goal - done),
      goalHours: 0,
      goalMinutes: goal,
      studiedToday: Duration(minutes: done),
      breakAfterMinutes: Json.intOrNull(data, 'breakAfterMinutes'),
      items: [for (var i = 0; i < items.length; i++) planItem(items[i], i)],
    );
  }

  /// One `NextItem` → plan row. Title = topic; detail = the server's reason and subject.
  static PlanItem planItem(Map<String, dynamic> n, [int index = 0]) {
    final kind = Json.strOrNull(n, 'kind');
    final practiceSetId = Json.strOrNull(n, 'practiceSetId');
    final lessonId = Json.strOrNull(n, 'lessonId');
    final minutes = Json.integer(n, 'minutes', 0);
    final reason = Json.strOrNull(n, 'reason') ?? '';
    final subject = Json.strOrNull(n, 'subjectName') ?? '';
    return PlanItem(
      id: '${kind ?? 'item'}-${Json.strOrNull(n, 'topicId') ?? index}',
      title: Json.strOrNull(n, 'topicName') ?? '',
      kind: kind == 'REVISION'
          ? PlanItemKind.revision
          : practiceSetId != null
          ? PlanItemKind.practice
          : PlanItemKind.video,
      detail: [reason, subject].where((s) => s.isNotEmpty).join(' · '),
      state: PlanItemState.upcoming,
      durationLabel: minutes > 0 ? '$minutes min' : null,
      practiceSetId: practiceSetId,
      lessonId: lessonId,
    );
  }

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// `yyyy-mm` → "December" ('' when malformed).
  static String monthName(String? month) {
    final m = int.tryParse(month?.split('-').elementAtOrNull(1) ?? '');
    return m == null || m < 1 || m > 12 ? '' : _months[m - 1];
  }

  /// `ConceptScore` → highlight (topic name, subject, percent).
  static ConceptHighlight concept(Map<String, dynamic> c) => ConceptHighlight(
    name: Json.refName(c['topic']),
    subject: Json.refName(c['subject']),
    percent: Json.intOrNull(c, 'percent'),
  );

  /// `AttemptSummary` → recent test row.
  static RecentTest recentTest(Map<String, dynamic> a) => RecentTest(
    testId: Json.str(a, 'setId'),
    attemptId: Json.str(a, 'id'),
    title: Json.str(a, 'title'),
    subject: Json.refName(a['subject']),
    scorePercent: Json.integer(a, 'percent', 0),
    submittedAt: Json.date(a, 'submittedAt'),
  );
}
