import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';

/// Progress from `GET /students/:id/progress` (docs/API_DOCUMENTATION.md). Mapping notes:
/// - there is no monthly goal in the API, so the goal card is hidden (`goalHours: 0`);
/// - subject `percent` is the average test score (0 before any attempt); mastery *levels*
///   (PRG-02) are not computed by the backend yet, so `level` is null except "not started"
///   for subjects without attempts;
/// - per-subject concept lists and today's plan have no endpoint yet and report that plainly.
class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;
  final String? Function() _studentId;

  static const notAvailable = Failure(
    code: 'NOT_AVAILABLE',
    message: 'This view is coming soon.',
  );

  String get _id {
    final id = _studentId();
    if (id == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'No child is selected.');
    }
    return Uri.encodeComponent(id);
  }

  @override
  Future<ProgressOverview> overview() async =>
      parse(await _api.get('/students/$_id/progress'));

  @override
  Future<SubjectConcepts> concepts(String subjectId) async =>
      throw notAvailable;

  @override
  Future<TodayPlan> todayPlan() async => throw notAvailable;

  /// Maps the response (public for unit tests).
  static ProgressOverview parse(Object? body) {
    final data = Json.map(body);
    final today = data['today'] as String?;
    return ProgressOverview(
      streakDays: Json.integer(data, 'streakDays', 0),
      goalMonth: '',
      goalHours: 0,
      doneHours: 0,
      dailyPaceMinutes: 0,
      onTrack: true,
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
            level: Json.integer(s, 'attemptsCount', 0) == 0
                ? MasteryLevel.notStarted
                : null,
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
