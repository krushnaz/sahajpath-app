import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/lesson_repository_impl.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';

/// Real lesson from the Video library, as `GET …/lessons/{id}/video` returns it.
final playback = <String, dynamic>{
  'lessonId': 'l1',
  'title': 'How shadows form',
  'description': '',
  'language': 'en',
  'version': 2,
  'durationSec': 95,
  'chapter': {'id': 'c1', 'name': 'Light'},
  'topic': {'id': 't1', 'name': 'Shadows'},
  'video': {
    'url': 'http://127.0.0.1:4000/api/v1/storage/get?sig=x',
    'contentType': 'video/mp4',
    'expiresAt': '2026-11-27T10:10:00.000Z',
  },
  'thumbnail': {
    'url': 'http://127.0.0.1:4000/thumb',
    'expiresAt': '2026-11-27T10:10:00.000Z',
  },
};

class _RealLesson implements LessonRepository {
  @override
  Future<Lesson> getLesson(String lessonId) async =>
      LessonRepositoryImpl.fromPlayback(playback);
  @override
  Future<StudyLimits> getStudyLimits() async =>
      LessonRepositoryImpl.defaultLimits;
  @override
  Future<LessonSummary> getSummary(String lessonId) =>
      throw UnimplementedError();
}

void main() {
  test(
    'playback maps to a lesson with a real video and no invented content',
    () {
      final lesson = LessonRepositoryImpl.fromPlayback(playback);
      expect(lesson.video?.url, contains('/storage/get'));
      expect(lesson.video?.version, 2);
      expect(lesson.duration, const Duration(seconds: 95));
      expect(lesson.posterUrl, 'http://127.0.0.1:4000/thumb');
      expect(lesson.chapterTitle, 'Light');
      expect(lesson.transcript, isEmpty);
      expect(lesson.quickChecks, isEmpty);
      expect(lesson.teacherName, isEmpty);
    },
  );

  test('maps the transcript, notes and up-next lessons when the backend sends them', () {
    final lesson = LessonRepositoryImpl.fromPlayback({
      ...playback,
      'transcript': [
        {'startSec': 0, 'endSec': 5.35, 'text': 'নমস্কার!'},
        {'startSec': 5.4, 'endSec': 13.2, 'text': 'দ্বিতীয় লাইন'},
        {'bad': true},
      ],
      'notes': ['মূল কথা', 3],
      'upNext': [
        {'lessonId': 'l2', 'title': 'পরের পাঠ', 'durationSec': 187},
        {'title': 'no id'},
      ],
    });
    expect(lesson.transcript.map((l) => l.text), ['নমস্কার!', 'দ্বিতীয় লাইন']);
    expect(lesson.transcript[1].at, const Duration(milliseconds: 5400));
    expect(lesson.notes, ['মূল কথা']);
    expect(lesson.upNext.single.id, 'l2');
    expect(lesson.upNext.single.duration, const Duration(seconds: 187));
  });

  test('a malformed playback response is a Failure, not a crash', () {
    expect(
      () => LessonRepositoryImpl.fromPlayback({'lessonId': 'l1'}),
      throwsA(isA<Failure>()),
    );
  });

  test(
    'real lessons say doubts are unavailable instead of a made-up citation',
    () {
      expect(
        UnavailableDoubtRepository().ask(
          const DoubtQuestion(
            lessonId: 'l1',
            text: 'Why?',
            at: Duration.zero,
            mode: DoubtInputMode.typed,
          ),
        ),
        throwsA(
          isA<Failure>().having(
            (f) => f.code,
            'code',
            UnavailableDoubtRepository.code,
          ),
        ),
      );
    },
  );

  group('LessonCubit with a real video', () {
    late LessonCubit cubit;
    setUp(() async {
      cubit = LessonCubit(
        lessonId: 'l1',
        lessons: _RealLesson(),
        doubts: UnavailableDoubtRepository(),
        tick: const Duration(milliseconds: 1),
      );
      await cubit.load();
    });
    tearDown(() => cubit.close());

    test('starts at 0 and does not run the simulated clock', () async {
      expect(cubit.state.position, Duration.zero);
      expect(cubit.state.playing, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(cubit.state.position, Duration.zero);
    });

    test('follows the player position and completes when the video ends', () {
      cubit.onVideoPosition(const Duration(seconds: 1));
      expect(cubit.state.position, const Duration(seconds: 1));
      expect(cubit.state.studied, const Duration(seconds: 1));
      // A jump (seek) moves the position but is not counted as study time.
      cubit.onVideoPosition(const Duration(seconds: 40));
      expect(cubit.state.studied, const Duration(seconds: 1));
      cubit.onVideoEnded();
      expect(cubit.state.completed, isTrue);
    });
  });

  test('setup options are parsed from the Master Admin response', () {
    final options = SetupOptionsRepositoryImpl.parse({
      'boards': [
        {
          'id': 'b1',
          'code': 'TSB',
          'name': 'Test State Board',
          'grades': [
            {
              'id': 'g6',
              'name': 'Class 6',
              'number': 6,
              'subjects': [
                {'id': 's1', 'name': 'Science', 'code': null},
              ],
            },
          ],
        },
        {'id': 'b2', 'code': 'OTH', 'name': 'Other', 'grades': <Object>[]},
      ],
      'languages': [
        {'code': 'mr', 'name': 'Marathi', 'nativeName': 'मराठी'},
      ],
      'interests': [
        {'id': 'i1', 'label': 'Kabaddi', 'emoji': null},
      ],
    });
    expect(options.gradeNumbers, [6]);
    expect(options.boardsFor(6).map((b) => b.code), ['TSB']);
    expect(options.subjectsFor('TSB', 6).single.name, 'Science');
    expect(options.languages.single.label, 'मराठी Marathi');
    expect(options.interests.single.label, 'Kabaddi');
    expect(options.boardName('TSB'), 'Test State Board');
    expect(options.subjectName('s1'), 'Science');
  });
}
