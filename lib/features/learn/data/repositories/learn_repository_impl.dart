import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/domain/repositories/learn_repository.dart';

/// Learn tab backed by the student library API (FLW-01, FLW-03):
///   GET /students/{id}/library/subjects
///   GET /students/{id}/library/subjects/{subjectId}/chapters
///   GET /students/{id}/library/chapters/{chapterId}
///   GET /students/{id}/library/chapters/{chapterId}/lessons   (Video library, published only)
///   GET /students/{id}/library/search?q=
///
/// The backend decides board, class and medium from the child's profile and returns only
/// Master Admin–approved chapters. Mapping notes:
/// - a chapter's lessons are the Video library lessons published in the child's medium;
/// - progress is not tracked yet, so everything is "not started" (PRG-* arrives later);
/// - chapter practice is shown when the chapter has approved questions.
class LearnRepositoryImpl implements LearnRepository {
  LearnRepositoryImpl(this._api);

  final ApiClient _api;

  String _base(String studentId) =>
      '/students/${Uri.encodeComponent(studentId)}/library';

  @override
  Future<LearnOverview> overview(String studentId) async {
    final data = _map(await _api.get('${_base(studentId)}/subjects'));
    final context = _map(data['context']);
    return LearnOverview(
      grade: _int(_map(context['grade']), 'number'),
      board: _boardLabel(_map(context['board'])),
      medium: mediumLabel(_str(context, 'language')),
      subjects: _list(data['subjects'])
          .map(
            (s) => LearnSubject(
              id: _str(s, 'id'),
              name: _str(s, 'name'),
              kind: subjectKind(_str(s, 'name'), s['code'] as String?),
              currentChapter: 0,
              totalChapters: _int(s, 'chapterCount'),
            ),
          )
          .toList(),
      recentlyWatched: const [],
    );
  }

  @override
  Future<SubjectChapters> subject(String studentId, String subjectId) async {
    final data = _map(
      await _api.get(
        '${_base(studentId)}/subjects/${Uri.encodeComponent(subjectId)}/chapters',
      ),
    );
    final context = _map(data['context']);
    final subject = _map(data['subject']);
    final chapters = _list(data['chapters'])
        .map(
          (c) => ChapterSummary(
            id: _str(c, 'id'),
            number: _int(c, 'number'),
            title: _str(c, 'name'),
            lessonCount: _int(c, 'topicCount'),
            minutes: 0,
            status: ProgressStatus.notStarted,
          ),
        )
        .toList();
    return SubjectChapters(
      subject: LearnSubject(
        id: _str(subject, 'id'),
        name: _str(subject, 'name'),
        kind: subjectKind(_str(subject, 'name'), subject['code'] as String?),
        currentChapter: 0,
        totalChapters: chapters.length,
      ),
      grade: _int(_map(context['grade']), 'number'),
      board: _boardLabel(_map(context['board'])),
      chapters: chapters,
    );
  }

  @override
  Future<ChapterDetail> chapter(
    String studentId,
    String subjectId,
    String chapterId,
  ) async {
    final encoded = Uri.encodeComponent(chapterId);
    final responses = await Future.wait([
      _api.get('${_base(studentId)}/chapters/$encoded'),
      _api.get('${_base(studentId)}/chapters/$encoded/lessons'),
    ]);
    final data = _map(responses[0]);
    final subject = _map(data['subject']);
    final chapter = _map(data['chapter']);
    final number = _int(chapter, 'number');
    final questions = _int(_map(data['approvedContent']), 'QUESTION');
    final lessons = publishedLessons(
      _map(responses[1]),
      subjectName: _str(subject, 'name'),
      chapterNumber: number,
    );
    final seconds = lessons.fold<int>(0, (sum, l) => sum + l.seconds);
    return ChapterDetail(
      id: _str(chapter, 'id'),
      subjectId: _str(subject, 'id'),
      subjectName: _str(subject, 'name'),
      number: number,
      title: _str(chapter, 'name'),
      minutes: (seconds / 60).round(),
      progress: 0,
      lessons: [for (final l in lessons) l.summary],
      practice: questions > 0
          ? ChapterPractice(
              testId: _str(chapter, 'id'),
              questionCount: questions,
              unlocksAfterLesson: lessons.length,
              locked: false,
            )
          : null,
    );
  }

  @override
  Future<SearchResults> search(String studentId, String query) async {
    if (query.trim().length < 2) return const SearchResults();
    final data = _map(
      await _api.get('${_base(studentId)}/search', query: {'q': query.trim()}),
    );
    // Topic hits are not lessons: opening one would find no video, so they are not listed as
    // lessons. Search over published lesson videos is still to be added on the backend.
    return SearchResults(
      concepts: _list(data['concepts'])
          .map(
            (c) => ConceptHit(
              name: _str(c, 'name'),
              subjectId: _str(c, 'subjectId'),
              level: ConceptLevel.notStarted,
            ),
          )
          .toList(),
    );
  }

  /// Offline downloads are not implemented yet (needs the lesson player and drift cache).
  @override
  Future<List<LessonSummary>> downloads(String studentId) async => const [];

  // ── mapping helpers (public where unit-tested) ──

  /// Lessons of `GET …/chapters/{id}/lessons` that have a published video in the child's
  /// medium, in topic then lesson order. Lessons published only in other languages are left
  /// out: the player plays the child's medium, so they could not be opened.
  static List<({LessonSummary summary, int seconds})> publishedLessons(
    Map<String, dynamic> data, {
    required String subjectName,
    required int chapterNumber,
  }) => [
    for (final topic in _list(data['topics']))
      for (final lesson in _list(topic['lessons']))
        if (lesson['video'] is Map<String, dynamic>)
          (
            summary: LessonSummary(
              id: _str(lesson, 'id'),
              title: _str(lesson, 'title'),
              duration: clock(_int(_map(lesson['video']), 'durationSec')),
              minutes: (_int(_map(lesson['video']), 'durationSec') / 60).ceil(),
              status: ProgressStatus.notStarted,
              subjectName: subjectName,
              chapterNumber: chapterNumber,
              thumbnailUrl: _thumbnailUrl(lesson['video']),
            ),
            seconds: _int(_map(lesson['video']), 'durationSec'),
          ),
  ];

  static String? _thumbnailUrl(Object? video) {
    final thumb = video is Map ? video['thumbnail'] : null;
    final url = thumb is Map ? thumb['url'] : null;
    return url is String && url.isNotEmpty ? url : null;
  }

  /// 95 → "1:35".
  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  static String mediumLabel(String language) => switch (language) {
    'en' => 'English',
    'hi' => 'Hindi',
    'mr' => 'Marathi',
    'bn' => 'Bengali',
    _ => language,
  };

  /// Icon/colour family for a subject, guessed from its name or code. Unknown subjects use
  /// [SubjectKind.other]; nothing else depends on this.
  static SubjectKind subjectKind(String name, String? code) {
    final text = '${code ?? ''} $name'.toLowerCase();
    bool has(List<String> words) => words.any(text.contains);
    if (has(['math', 'गणित'])) return SubjectKind.maths;
    if (has(['social', 'history', 'geography', 'civics', 'सामाजिक'])) {
      return SubjectKind.socialScience;
    }
    if (has(['science', 'विज्ञान'])) return SubjectKind.science;
    if (has(['english'])) return SubjectKind.english;
    if (has(['hindi', 'हिंदी', 'हिन्दी'])) return SubjectKind.hindi;
    if (has(['computer', 'ict'])) return SubjectKind.computer;
    return SubjectKind.other;
  }

  static String _boardLabel(Map<String, dynamic> board) =>
      (board['code'] as String?) ?? _str(board, 'name');

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed library response.');
  }

  static List<Map<String, dynamic>> _list(Object? value) {
    if (value is List) return value.map(_map).toList();
    throw const Failure.unknown('Malformed library response.');
  }

  static String _str(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String) return value;
    throw const Failure.unknown('Malformed library response.');
  }

  static int _int(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is num) return value.toInt();
    throw const Failure.unknown('Malformed library response.');
  }
}
