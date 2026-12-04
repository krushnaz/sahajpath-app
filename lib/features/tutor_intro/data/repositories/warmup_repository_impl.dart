import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/tutor_intro_strings.dart';

/// Starting check (ACC-04) against `/students/:id/starting-check` (docs/API_DOCUMENTATION.md,
/// "Full Step 1"). Mapping notes:
/// - the screen works with option *indexes*; the server with option *ids*. The check id and each
///   question's option ids from the last GET are remembered per child to translate answers;
/// - questions are not personalised by the server, so `personalisedFor` is always null;
/// - `startingPoint` completes the remembered check (idempotent) or, without one, reads the
///   latest completed result.
class WarmupRepositoryImpl implements WarmupRepository {
  WarmupRepositoryImpl(this._api);

  final ApiClient _api;

  /// studentId → the open check last read for that child.
  final Map<String, StartingCheck> _checks = {};

  String _base(String studentId) =>
      '/students/${Uri.encodeComponent(studentId)}/starting-check';

  Future<StartingCheck> _load(String studentId) async {
    final check = parse(await _api.get(_base(studentId)));
    _checks[studentId] = check;
    return check;
  }

  @override
  Future<List<WarmupSubject>> subjects(String studentId) async =>
      (await _load(studentId)).subjects;

  @override
  Future<List<WarmupQuestion>> questions(Student child) async =>
      (await _load(child.id)).questions;

  @override
  Future<void> recordAnswer({
    required String studentId,
    required String questionId,
    int? chosenIndex,
  }) async {
    final check = _checks[studentId] ?? await _load(studentId);
    final options = check.optionIds[questionId];
    if (options == null) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'This question is no longer part of the warm-up.',
      );
    }
    final optionId = chosenIndex == null
        ? null
        : (chosenIndex >= 0 && chosenIndex < options.length
              ? options[chosenIndex]
              : throw const Failure.unknown('Unknown option.'));
    await _api.post(
      '${_base(studentId)}/${Uri.encodeComponent(check.id)}/answers',
      body: {'questionId': questionId, 'optionId': optionId},
    );
  }

  @override
  Future<StartingPoint> startingPoint(String studentId) async {
    final check = _checks[studentId];
    if (check == null) {
      return parseResult(await _api.get('${_base(studentId)}/result'));
    }
    return parseResult(
      await _api.post(
        '${_base(studentId)}/${Uri.encodeComponent(check.id)}/complete',
      ),
    );
  }

  /// Maps `StartingCheck` (public for unit tests). Questions whose correct option is not among
  /// their options are dropped rather than shown with a wrong key.
  static StartingCheck parse(Object? body) {
    final data = Json.map(body, 'starting check');
    final questions = <WarmupQuestion>[];
    final optionIds = <String, List<String>>{};
    for (final q in Json.list(data['questions'], 'questions')) {
      final options = Json.list(q['options'], 'options');
      final ids = [for (final o in options) Json.str(o, 'id')];
      final correct = ids.indexOf(Json.strOrNull(q, 'correctOptionId') ?? '');
      if (correct < 0) continue;
      final id = Json.str(q, 'id');
      optionIds[id] = ids;
      questions.add(
        WarmupQuestion(
          id: id,
          subject: Json.strOrNull(q, 'subject') ?? '',
          topic: Json.strOrNull(q, 'topic') ?? '',
          prompt: Json.str(q, 'prompt'),
          options: [for (final o in options) Json.str(o, 'text')],
          correctIndex: correct,
          explanation: Json.strOrNull(q, 'explanation') ?? '',
        ),
      );
    }
    return StartingCheck(
      id: Json.str(data, 'id'),
      subjects: [
        for (final s in Json.list(data['subjects'], 'subjects'))
          WarmupSubject(
            id: Json.str(s, 'id'),
            name: Json.str(s, 'name'),
            questionCount: Json.integer(s, 'questionCount', 0),
            minutes: Json.integer(s, 'minutes', 0),
          ),
      ],
      questions: questions,
      optionIds: optionIds,
    );
  }

  /// Maps `StartingCheckResult` (public for unit tests).
  static StartingPoint parseResult(Object? body) {
    final data = Json.map(body, 'starting check result');
    final plan = Json.mapOrNull(data['plan']) ?? const <String, dynamic>{};
    return StartingPoint(
      subjects: [
        for (final s in Json.list(data['subjects'], 'subjects')) _subject(s),
      ],
      planLessons: Json.integer(plan, 'lessons', 0),
      planPractice: Json.integer(plan, 'practice', 0),
      planMinutes: Json.integer(plan, 'minutes', 0),
    );
  }

  static SubjectStartingPoint _subject(Map<String, dynamic> s) {
    final level = switch (Json.strOrNull(s, 'level')) {
      'STRONG' => SubjectLevel.improving,
      'NEEDS_SUPPORT' => SubjectLevel.needsSupport,
      _ => SubjectLevel.practising,
    };
    final focus = Json.strOrNull(s, 'focusTopic');
    final strong = Json.strOrNull(s, 'strongTopic');
    final workOn = focus == null ? null : TutorIntroStrings.workOn(focus);
    final strongIn = strong == null ? null : TutorIntroStrings.strongIn(strong);
    return SubjectStartingPoint(
      subject: Json.strOrNull(s, 'subject') ?? '',
      percent: (Json.number(s, 'percent', 0) / 100).clamp(0, 1).toDouble(),
      note:
          (level == SubjectLevel.improving
              ? strongIn ?? workOn
              : workOn ?? strongIn) ??
          '',
      level: level,
    );
  }
}

/// Parsed open starting check: what the screens show plus the ids needed to answer.
class StartingCheck {
  const StartingCheck({
    required this.id,
    required this.subjects,
    required this.questions,
    required this.optionIds,
  });

  final String id;
  final List<WarmupSubject> subjects;
  final List<WarmupQuestion> questions;

  /// questionId → option ids in display order.
  final Map<String, List<String>> optionIds;
}
