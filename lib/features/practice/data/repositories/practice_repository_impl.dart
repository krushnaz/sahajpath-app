import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';

/// Practice sets and graded attempts (docs/API_DOCUMENTATION.md, "Student practice"):
///   GET  /students/:id/practice-sets                 -> { items }
///   GET  /students/:id/practice-sets/:setId          -> set + questions (no answer keys)
///   POST /students/:id/practice-sets/:setId/attempts/start -> TestStart (timed sets, Full Step 3)
///   POST /students/:id/practice-sets/:setId/attempts -> AttemptDetail (graded on the server)
///   GET  /students/:id/attempts?setId=&limit=1       -> { data, nextCursor }
///   GET  /students/:id/attempts/:attemptId           -> AttemptDetail
///
/// The app's "test id" is the practice set id. Marking is synchronous, so there is no marking
/// stream ([liveMarking] is false) and the result comes straight from the POST response.
/// Short answers are marked by the server: by the AI marker against a marking guide
/// (`gradingMethod: AI_RUBRIC`, with `aiMarking` feedback) or by keywords (`KEYWORD_MATCH`),
/// never by the client. Timed sets must be started first; a late or unstarted submission
/// fails with 409 `TEST_TIME_UP` / `TEST_NOT_STARTED`.
class PracticeRepositoryImpl implements PracticeRepository, TestRepository {
  PracticeRepositoryImpl(this._api, this._studentId, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final ApiClient _api;
  final String? Function() _studentId;
  final DateTime Function() _now;

  final Map<String, TestPaper> _papers = {};

  /// Latest attempt (raw AttemptDetail) per set id.
  final Map<String, Map<String, dynamic>> _attempts = {};

  String get _base {
    final id = _studentId();
    if (id == null || id.isEmpty) {
      throw const Failure(code: 'NOT_FOUND', message: 'No child is selected.');
    }
    return '/students/${Uri.encodeComponent(id)}';
  }

  String _set(String setId) =>
      '$_base/practice-sets/${Uri.encodeComponent(setId)}';

  @override
  bool get liveMarking => false;

  // ── Practice tab ──

  @override
  Future<PracticeOverview> overview() async {
    final data = Json.map(await _api.get('$_base/practice-sets'));
    final tasks = Json.list(data['items'], 'items').map(task).toList();
    final weekAgo = _now().subtract(const Duration(days: 7));
    final todo = [
      for (final t in tasks)
        if (t.$1.state != PracticeState.checked) t.$1,
    ];
    final done = [
      for (final t in tasks)
        if (t.$1.state == PracticeState.checked) t.$1,
    ];
    return PracticeOverview(
      library: true,
      dueCount: todo.length,
      upcomingCount: done.length,
      doneThisWeek: tasks
          .where((t) => t.$2 != null && t.$2!.isAfter(weekAgo))
          .length,
      dueToday: todo,
      upcoming: done,
    );
  }

  /// One `StudentPracticeSet` → card + last attempt time (public for tests).
  static (PracticeTask, DateTime?) task(Map<String, dynamic> s) {
    final subject = Json.refName(s['subject']);
    final chapter = Json.refName(s['chapter']);
    final count = Json.integer(s, 'questionCount', 0);
    final minutes = Json.intOrNull(s, 'durationMinutes');
    final last = Json.mapOrNull(s['lastAttempt']);
    final best = Json.intOrNull(s, 'bestPercent');
    final attempts = Json.integer(s, 'attemptCount', 0);
    final difficulty = Json.strOrNull(s, 'difficulty');
    return (
      PracticeTask(
        id: Json.str(s, 'id'),
        title: Json.strOrNull(s, 'title') ?? '',
        kind: switch (Json.strOrNull(s, 'type')) {
          'TEST' => PracticeKind.test,
          'QUIZ' => PracticeKind.quiz,
          _ => PracticeKind.practice,
        },
        state: last == null ? PracticeState.notStarted : PracticeState.checked,
        detail: [
          if (subject.isNotEmpty) subject,
          PracticeStrings.questionCount(count),
          if (minutes != null && minutes > 0) PracticeStrings.minutes(minutes),
        ].join(' · '),
        footnote: last == null
            ? (chapter.isEmpty ? PracticeStrings.notStarted : chapter)
            : PracticeStrings.bestOf(best ?? 0, attempts),
        badge: last == null
            ? (difficulty == null
                  ? null
                  : PracticeStrings.difficultyLabel(difficulty))
            : '${Json.integer(last, 'percent', 0)}%',
        subject: subject.isEmpty ? null : subject,
        difficulty: difficulty,
      ),
      last == null ? null : Json.date(last, 'submittedAt'),
    );
  }

  // ── Attempt ──

  @override
  Future<TestPaper> paper(String testId) async {
    final paper = parsePaper(await _api.get(_set(testId)));
    _papers[testId] = paper;
    return paper;
  }

  /// `GET /practice-sets/:setId` → paper (public for tests).
  static TestPaper parsePaper(Object? body) {
    final s = Json.map(body, 'practice set');
    final minutes = Json.intOrNull(s, 'durationMinutes') ?? 0;
    return TestPaper(
      id: Json.str(s, 'id'),
      title: Json.strOrNull(s, 'title') ?? '',
      description: Json.strOrNull(s, 'description') ?? '',
      timeLimit: Duration(minutes: minutes),
      dueLabel: '',
      isPractice: Json.strOrNull(s, 'type') == 'PRACTICE',
      questions: [
        for (final (i, q) in Json.list(s['questions'], 'questions').indexed)
          _question(q, i),
      ],
    );
  }

  static QuestionType questionType(String? code) => switch (code) {
    'MULTI_SELECT' => QuestionType.multiSelect,
    'TRUE_FALSE' => QuestionType.trueFalse,
    'FILL_BLANK' => QuestionType.fillBlank,
    'SHORT_ANSWER' => QuestionType.shortAnswer,
    _ => QuestionType.mcq,
  };

  static TestQuestion _question(Map<String, dynamic> q, int index) {
    final type = questionType(Json.strOrNull(q, 'type'));
    var options = Json.list(q['options']);
    if (type == QuestionType.trueFalse && options.isEmpty) {
      options = const [
        {'id': 'true', 'text': 'True'},
        {'id': 'false', 'text': 'False'},
      ];
    }
    return TestQuestion(
      id: Json.str(q, 'id'),
      number: Json.integer(q, 'number', index + 1),
      type: type,
      marks: Json.number(q, 'marks', 1),
      prompt: Json.strOrNull(q, 'prompt') ?? '',
      options: [for (final o in options) Json.strOrNull(o, 'text') ?? ''],
      optionIds: [for (final o in options) Json.str(o, 'id')],
    );
  }

  /// Converts the attempt's local answers into the API format (public for tests).
  static List<Map<String, Object>> answersBody(
    TestPaper paper,
    Map<String, String> answers,
  ) {
    String? id(TestQuestion q, String index) {
      final i = int.tryParse(index.trim());
      if (i == null || i < 0 || i >= q.optionIds.length) return null;
      return q.optionIds[i];
    }

    final out = <Map<String, Object>>[];
    for (final q in paper.questions) {
      final raw = answers[q.id];
      if (raw == null || raw.trim().isEmpty) continue;
      final Object? value = switch (q.type) {
        QuestionType.mcq => id(q, raw),
        QuestionType.trueFalse => switch (id(q, raw)) {
          final String v => v.toLowerCase() == 'true',
          null => null,
        },
        QuestionType.multiSelect => [
          for (final part in raw.split(','))
            if (id(q, part) case final String v) v,
        ],
        QuestionType.fillBlank || QuestionType.shortAnswer => raw.trim(),
      };
      if (value == null || (value is List && value.isEmpty)) continue;
      out.add({'questionId': q.id, 'answer': value});
    }
    return out;
  }

  @override
  Future<TestTimer?> startTimer(String testId) async {
    final sent = _now();
    final body = await _api.post('${_set(testId)}/attempts/start');
    final received = _now();
    // Device time at which the server read its clock: the middle of the round trip.
    return parseTimer(
      body,
      sent.add(
        Duration(microseconds: received.difference(sent).inMicroseconds ~/ 2),
      ),
    );
  }

  /// `TestStart` → timer; [deviceAt] is the device time matching `serverNow` (public for tests).
  static TestTimer parseTimer(Object? body, DateTime deviceAt) {
    final t = Json.map(body, 'test start');
    DateTime time(String key) =>
        Json.date(t, key) ??
        (throw Failure.unknown('Malformed response ($key).'));
    final serverNow = Json.date(t, 'serverNow');
    final endsAt = time('endsAt');
    return TestTimer(
      startId: Json.str(t, 'startId'),
      duration: Duration(minutes: Json.integer(t, 'durationMinutes', 0)),
      startedAt: time('startedAt'),
      endsAt: endsAt,
      deadlineAt: Json.date(t, 'deadlineAt') ?? endsAt,
      clockOffset: serverNow == null
          ? Duration.zero
          : serverNow.difference(deviceAt),
    );
  }

  @override
  Future<void> submit(TestSubmission submission) async {
    final set = _papers[submission.testId] ?? await paper(submission.testId);
    final body = await _api.post(
      '${_set(submission.testId)}/attempts',
      body: {
        'answers': answersBody(set, submission.answers),
        'durationSec': submission.timeTaken.inSeconds.clamp(0, 21600),
      },
    );
    _attempts[submission.testId] = Json.map(body, 'attempt');
  }

  /// Grading is synchronous: done as soon as [submit] returns.
  @override
  Stream<MarkingProgress> marking(String testId) async* {
    final paper = _papers[testId];
    final written = paper?.writtenCount ?? 0;
    final choice = paper?.mcqCount ?? 0;
    yield MarkingProgress(
      mcqMarked: choice,
      mcqTotal: choice,
      writtenRead: written,
      writtenTotal: written,
      textbookMatched: true,
      chapterLabel: '',
      done: true,
    );
  }

  Future<Map<String, dynamic>> _attempt(String setId) async {
    final cached = _attempts[setId];
    if (cached != null) return cached;
    final list = Json.map(
      await _api.get('$_base/attempts', query: {'setId': setId, 'limit': 1}),
    );
    final latest = Json.list(list['data']).firstOrNull;
    if (latest == null) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'No attempt yet for this practice.',
        statusCode: 404,
      );
    }
    final detail = Json.map(
      await _api.get(
        '$_base/attempts/${Uri.encodeComponent(Json.str(latest, 'id'))}',
      ),
    );
    _attempts[setId] = detail;
    return detail;
  }

  @override
  Future<TestResult> result(String testId) async =>
      parseResult(testId, await _attempt(testId));

  /// `AttemptDetail` → result screen (public for tests).
  static TestResult parseResult(String setId, Map<String, dynamic> a) {
    final answers = Json.list(a['answers']);
    num sum(bool written, String key) => answers
        .where(
          (x) => questionType(Json.strOrNull(x, 'type')).isWritten == written,
        )
        .fold<num>(0, (s, x) => s + Json.number(x, key, 0));
    final aiMarked = answers.any(_aiMarked);
    // AI-marked answers are also flagged `autoChecked`; only keyword marking gets the
    // "looked for key words" note.
    final keywordChecked =
        answers.any((x) => Json.boolean(x, 'autoChecked') && !_aiMarked(x)) ||
        (!aiMarked && Json.boolean(a, 'hasAutoCheckedAnswers'));
    return TestResult(
      testId: setId,
      attemptId: Json.strOrNull(a, 'id'),
      isPractice: Json.strOrNull(a, 'type') == 'PRACTICE',
      title: Json.strOrNull(a, 'title') ?? '',
      percent: Json.integer(a, 'percent', 0),
      mcqScore: sum(false, 'marksAwarded'),
      mcqTotal: sum(false, 'marks'),
      writtenScore: sum(true, 'marksAwarded'),
      writtenTotal: sum(true, 'marks'),
      timeTaken: Duration(seconds: Json.integer(a, 'durationSec', 0)),
      autoChecked: keywordChecked,
      aiMarked: aiMarked,
      correctCount: Json.integer(a, 'correctCount', 0),
      questionCount: Json.integer(a, 'questionCount', answers.length),
      firstQuestionId: answers.isEmpty
          ? ''
          : Json.str(answers.first, 'questionId'),
      workOn: [
        for (final x in answers)
          if (!Json.boolean(x, 'isCorrect'))
            WorkOnItem(
              questionId: Json.str(x, 'questionId'),
              questionNumber: Json.integer(x, 'number', 0),
              concept: _short(Json.strOrNull(x, 'prompt') ?? ''),
              level: !Json.boolean(x, 'answered')
                  ? MasteryLevel.notStarted
                  : Json.number(x, 'marksAwarded', 0) > 0
                  ? MasteryLevel.learning
                  : MasteryLevel.needsSupport,
            ),
      ],
    );
  }

  @override
  Future<AnswerReview> review(String testId, String questionId) async =>
      parseReview(testId, questionId, await _attempt(testId));

  /// One answer of an `AttemptDetail` → review screen (public for tests).
  static AnswerReview parseReview(
    String setId,
    String questionId,
    Map<String, dynamic> a,
  ) {
    final answers = Json.list(a['answers']);
    final index = answers.indexWhere(
      (x) => Json.strOrNull(x, 'questionId') == questionId,
    );
    if (index < 0) {
      throw const Failure(code: 'NOT_FOUND', message: 'Question not found.');
    }
    final x = answers[index];
    final type = questionType(Json.strOrNull(x, 'type'));
    final options = {
      for (final o in Json.list(x['options']))
        Json.str(o, 'id'): Json.strOrNull(o, 'text') ?? '',
    };
    String optionText(Object? id) =>
        options['$id'] ??
        (type == QuestionType.trueFalse
            ? ('$id' == 'true' ? 'True' : 'False')
            : '$id');

    final raw = x['answer'];
    final answered = Json.boolean(x, 'answered');
    final answer = !answered || raw == null
        ? ''
        : switch (type) {
            QuestionType.mcq || QuestionType.trueFalse => optionText(raw),
            QuestionType.multiSelect =>
              raw is List ? raw.map(optionText).join(', ') : optionText(raw),
            _ => '$raw',
          };
    final modelAnswer = Json.strOrNull(x, 'modelAnswer') ?? '';
    final accepted = Json.strings(x['acceptedAnswers']);
    final correct = switch (type) {
      QuestionType.mcq || QuestionType.trueFalse || QuestionType.multiSelect =>
        Json.strings(x['correctOptionIds']).map(optionText).join(', '),
      QuestionType.fillBlank => accepted.join(' / '),
      QuestionType.shortAnswer => modelAnswer,
    };
    final isCorrect = Json.boolean(x, 'isCorrect');
    final marks = Json.number(x, 'marks', 0);
    final awarded = Json.number(x, 'marksAwarded', 0);
    final keywords = Json.strings(x['keywords']);
    final matched = Json.strings(x['matchedKeywords']).toSet();

    final aiMarking = _aiMarked(x) ? parseAiMarking(x['aiMarking']) : null;

    final List<MarkingPoint> points;
    if (aiMarking != null) {
      // The AI marker's criteria are shown instead (no per-point marks in the response).
      points = const [];
    } else if (type == QuestionType.shortAnswer && keywords.isNotEmpty) {
      final hits = keywords.where(matched.contains).length;
      points = [
        for (final k in keywords)
          MarkingPoint(
            text: PracticeStrings.keywordPoint(k.split('|').join(' / ')),
            outcome: matched.contains(k)
                ? MarkOutcome.awarded
                : MarkOutcome.missed,
            marks: matched.contains(k) && hits > 0 ? awarded / hits : 0,
          ),
      ];
    } else {
      points = [
        MarkingPoint(
          text: !answered
              ? PracticeStrings.notAnswered
              : isCorrect
              ? PracticeStrings.correct
              : awarded > 0
              ? PracticeStrings.partlyCorrect
              : PracticeStrings.notCorrect,
          outcome: isCorrect
              ? MarkOutcome.awarded
              : awarded > 0
              ? MarkOutcome.partial
              : MarkOutcome.missed,
          marks: awarded,
        ),
      ];
    }

    final explanation = Json.strOrNull(x, 'explanation') ?? '';
    return AnswerReview(
      testId: setId,
      questionId: questionId,
      attemptId: Json.strOrNull(a, 'id'),
      isPractice: Json.strOrNull(a, 'type') == 'PRACTICE',
      number: Json.integer(x, 'number', index + 1),
      totalQuestions: answers.length,
      type: type,
      prompt: Json.strOrNull(x, 'prompt') ?? '',
      answer: answer,
      score: awarded,
      maxScore: marks,
      points: points,
      modelAnswer: modelAnswer,
      citation: _citation(Json.mapOrNull(x['source'])),
      isCorrect: isCorrect,
      correctAnswer: correct.isEmpty ? null : correct,
      explanation: explanation.isEmpty ? null : explanation,
      autoChecked: aiMarking == null && Json.boolean(x, 'autoChecked'),
      aiMarking: aiMarking,
      nextQuestionId: index + 1 < answers.length
          ? Json.strOrNull(answers[index + 1], 'questionId')
          : null,
    );
  }

  static bool _aiMarked(Map<String, dynamic> answer) =>
      Json.strOrNull(answer, 'gradingMethod') == 'AI_RUBRIC' &&
      answer['aiMarking'] is Map;

  /// `aiMarking` of one answer (public for tests). Null when missing or without feedback.
  static AiMarking? parseAiMarking(Object? value) {
    if (value is! Map) return null;
    final m = Json.map(value);
    final feedback = (Json.strOrNull(m, 'feedback') ?? '').trim();
    final criteria = [
      for (final c in Json.list(m['criteria']))
        if ((Json.strOrNull(c, 'criterion') ?? '').trim().isNotEmpty)
          AiCriterion(
            criterion: Json.str(c, 'criterion').trim(),
            met: Json.boolean(c, 'met'),
            comment: (Json.strOrNull(c, 'comment') ?? '').trim(),
          ),
    ];
    final mistakes = [
      for (final s in Json.strings(m['mistakes']))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    if (feedback.isEmpty && criteria.isEmpty) return null;
    return AiMarking(
      feedback: feedback,
      criteria: criteria,
      mistakes: mistakes,
    );
  }

  /// Textbook source exactly as the backend returns it (approved book chosen by staff).
  static String? _citation(Map<String, dynamic>? source) {
    if (source == null) return null;
    final title = Json.strOrNull(source, 'textbookTitle');
    if (title == null || title.isEmpty) return null;
    final from = Json.intOrNull(source, 'pageFrom');
    final to = Json.intOrNull(source, 'pageTo');
    if (from == null) return title;
    return to == null || to == from
        ? '$title, page $from'
        : '$title, pages $from–$to';
  }

  static String _short(String text) =>
      text.length <= 70 ? text : '${text.substring(0, 67).trimRight()}…';
}
