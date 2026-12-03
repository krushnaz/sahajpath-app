import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';

/// Lesson player backed by the Master Admin Video library:
///   GET /students/{id}/library/lessons/{lessonId}/video
///
/// The backend returns only the PUBLISHED version in the child's medium, for a chapter the child
/// can see, with short-lived signed URLs, plus the transcript, notes and up-next lessons when they
/// exist (empty lists otherwise). Not built on the backend yet, so empty here rather than
/// invented: quick checks and the teacher name.
class LessonRepositoryImpl implements LessonRepository {
  LessonRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;

  /// Active child (read when a lesson opens).
  final String? Function() _studentId;

  /// Defaults until study limits come from the backend (they are a Master Admin policy;
  /// see docs/IMPLEMENTATION_STATUS.md). No time is counted from before this lesson.
  static const defaultLimits = StudyLimits(
    studiedToday: Duration.zero,
    breakEvery: Duration(minutes: 40),
    breakLength: Duration(minutes: 5),
    snooze: Duration(minutes: 5),
    liveVoiceRemaining: Duration(minutes: 30),
    liveVoiceDaily: Duration(minutes: 30),
    liveVoiceResetsAt: '6:00 AM',
  );

  /// The last lesson loaded, so the summary can use its real title (no extra request).
  Lesson? _last;

  String _path(String lessonId) {
    final studentId = _studentId();
    if (studentId == null || studentId.isEmpty) {
      throw const Failure.unknown('No child profile is selected.');
    }
    return '/students/${Uri.encodeComponent(studentId)}/library/lessons/'
        '${Uri.encodeComponent(lessonId)}/video';
  }

  @override
  Future<Lesson> getLesson(String lessonId) async {
    final lesson = fromPlayback(_map(await _api.get(_path(lessonId))));
    _last = lesson;
    return lesson;
  }

  @override
  Future<StudyLimits> getStudyLimits() async => defaultLimits;

  /// Built from the lesson that was just watched. Progress tracking (PRG-*) is not built, so
  /// checks/doubts are 0 and the concept stage is unchanged rather than made up.
  @override
  Future<LessonSummary> getSummary(String lessonId) async {
    final lesson = _last?.id == lessonId ? _last! : await getLesson(lessonId);
    return LessonSummary(
      lessonId: lesson.id,
      subjectName: lesson.subjectName,
      chapterNumber: lesson.chapterNumber,
      lessonTitle: lesson.title,
      lessonNumber: lesson.lessonNumber,
      lessonCount: lesson.lessonCount,
      minutesWatched: (lesson.duration.inSeconds / 60).ceil(),
      doubtsAsked: 0,
      checksRight: 0,
      checksTotal: 0,
      conceptName: lesson.title,
      conceptFrom: ConceptStage.learning,
      conceptTo: ConceptStage.learning,
      practiceTestId: '',
      practiceQuestionCount: 0,
    );
  }

  /// Maps the playback response (public for unit tests).
  static Lesson fromPlayback(Map<String, dynamic> data) {
    final video = _map(data['video']);
    final chapter = _map(data['chapter']);
    final thumbnail = data['thumbnail'];
    return Lesson(
      id: _str(data, 'lessonId'),
      subjectName: '',
      chapterNumber: 0,
      chapterTitle: (chapter['name'] as String?) ?? '',
      lessonNumber: 1,
      lessonCount: 1,
      title: _str(data, 'title'),
      teacherName: '',
      duration: Duration(seconds: _int(data, 'durationSec')),
      conceptStage: ConceptStage.learning,
      posterImage: AppAssets.lessonReflection,
      posterUrl: thumbnail is Map<String, dynamic>
          ? thumbnail['url'] as String?
          : null,
      transcript: _transcript(data['transcript']),
      notes: _strings(data['notes']),
      upNext: _upNext(data['upNext']),
      quickChecks: const [],
      video: LessonVideoSource(
        url: _str(video, 'url'),
        contentType: _str(video, 'contentType'),
        expiresAt:
            DateTime.tryParse(_str(video, 'expiresAt')) ?? DateTime.now(),
        language: _str(data, 'language'),
        version: _int(data, 'version'),
      ),
    );
  }

  /// Timed narration from the backend (`[{ startSec, endSec, text }]`); empty when absent.
  static List<TranscriptLine> _transcript(Object? value) {
    if (value is! List) return const [];
    return [
      for (final cue in value)
        if (cue is Map && cue['startSec'] is num && cue['text'] is String)
          TranscriptLine(
            at: Duration(
              milliseconds: ((cue['startSec'] as num) * 1000).round(),
            ),
            text: cue['text'] as String,
          ),
    ];
  }

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  /// Next lessons of the chapter (`[{ lessonId, title, durationSec }]`).
  static List<UpNextLesson> _upNext(Object? value) {
    if (value is! List) return const [];
    return [
      for (final next in value)
        if (next is Map &&
            next['lessonId'] is String &&
            next['title'] is String)
          UpNextLesson(
            id: next['lessonId'] as String,
            title: next['title'] as String,
            duration: Duration(
              seconds: next['durationSec'] is num
                  ? (next['durationSec'] as num).toInt()
                  : 0,
            ),
            posterImage: AppAssets.lessonReflection,
            posterUrl: next['thumbnail'] is Map
                ? (next['thumbnail'] as Map)['url'] as String?
                : null,
          ),
    ];
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed lesson response.');
  }

  static String _str(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String) return value;
    throw const Failure.unknown('Malformed lesson response.');
  }

  static int _int(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is num) return value.toInt();
    throw const Failure.unknown('Malformed lesson response.');
  }
}

/// Doubt answering needs the tutor backend (RAG over the approved textbook, safety filters),
/// which is not built yet. Until then a real lesson says so plainly instead of showing a demo
/// answer with a citation that would not belong to this lesson (no invented citations).
class UnavailableDoubtRepository implements DoubtRepository {
  static const code = 'TUTOR_UNAVAILABLE';

  @override
  Future<TutorExplanation> ask(DoubtQuestion question) async {
    throw const Failure(
      code: code,
      message: 'Asking doubts during a lesson is coming soon. Please ask your teacher or parent for now.',
    );
  }
}
