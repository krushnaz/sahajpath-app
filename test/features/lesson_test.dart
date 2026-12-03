import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/mock_lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_summary_cubit.dart';

class _FailingDoubts extends Mock implements DoubtRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const DoubtQuestion(
        lessonId: '',
        at: Duration.zero,
        text: '',
        mode: DoubtInputMode.typed,
      ),
    );
  });

  /// A cubit whose real clock never fires; tests advance time with [LessonCubit.debugTick].
  LessonCubit cubit({DoubtRepository? doubts}) => LessonCubit(
    lessonId: DemoLessons.reflectionId,
    lessons: MockLessonRepository(latency: Duration.zero),
    doubts: doubts ?? MockDoubtRepository(latency: Duration.zero),
    tick: const Duration(hours: 1),
  );

  Future<LessonCubit> loaded({DoubtRepository? doubts}) async {
    final c = cubit(doubts: doubts);
    await c.load();
    return c;
  }

  test('load resumes at 04:12 and starts playing', () async {
    final c = await loaded();
    expect(c.state.status, LoadStatus.success);
    expect(c.state.position, LessonCubit.resumeAt);
    expect(c.state.playing, isTrue);
    expect(c.state.voiceLeft, const Duration(minutes: 1));
    expect(c.state.activeLine, 1);
    await c.close();
  });

  test('ask → answer → resume (pause, ask, understand)', () async {
    final c = await loaded();
    c.openAsk();
    expect(c.state.panel, LessonPanel.ask);
    expect(c.state.playing, isFalse);
    expect(c.state.listening, isTrue);

    c.setDraft('Why are both angles always equal?');
    await c.stopListening();
    expect(c.state.panel, LessonPanel.answer);
    expect(c.state.answer, isNotNull);
    expect(c.state.answer!.citation, isNotNull);
    expect(c.state.askedQuestion, 'Why are both angles always equal?');
    expect(c.state.doubtsAsked, 1);
    expect(c.state.voiceLeft, Duration.zero);

    await c.explainDifferently();
    expect(c.state.doubtsAsked, 1, reason: 'rephrase is not a new doubt');

    c.resumeAfterAnswer();
    expect(c.state.panel, LessonPanel.none);
    expect(c.state.playing, isTrue);
    await c.close();
  });

  test('voice used up opens the daily limit; typing still works', () async {
    final c = await loaded();
    c.openAsk();
    await c.submitDoubt('What is the normal?');
    c.resumeAfterAnswer();

    c.openAsk();
    expect(c.state.panel, LessonPanel.dailyLimit);

    c.openAsk(mode: DoubtInputMode.typed);
    expect(c.state.panel, LessonPanel.ask);
    expect(c.state.askMode, DoubtInputMode.typed);
    expect(c.state.listening, isFalse);
    await c.close();
  });

  test('empty doubt is not sent', () async {
    final c = await loaded();
    c.openAsk(mode: DoubtInputMode.typed);
    await c.submitDoubt('   ');
    expect(c.state.panel, LessonPanel.ask);
    expect(c.state.doubtsAsked, 0);
    await c.close();
  });

  test('a failed doubt returns to typing with the question kept', () async {
    final doubts = _FailingDoubts();
    when(() => doubts.ask(any())).thenThrow(const Failure.network());
    final c = await loaded(doubts: doubts);
    c.openAsk();
    await c.submitDoubt('Why?');
    expect(c.state.panel, LessonPanel.ask);
    expect(c.state.askMode, DoubtInputMode.typed);
    expect(c.state.draft, 'Why?');
    expect(c.state.actionFailure, const Failure.network());
    expect(c.state.doubtsAsked, 0);
    await c.close();
  });

  test('quick check pauses at its time, scores once, then resumes', () async {
    final c = await loaded();
    c.seek(const Duration(minutes: 7, seconds: 9));
    c.debugTick();
    expect(c.state.panel, LessonPanel.quickCheck);
    expect(c.state.checkIndex, 0);
    expect(c.state.playing, isFalse);

    c.submitCheck(); // nothing selected: ignored
    expect(c.state.checkSubmitted, isFalse);

    c
      ..selectOption(1)
      ..submitCheck();
    expect(c.state.checkCorrect, isTrue);
    expect(c.state.checksRight, 1);

    c.continueAfterCheck();
    expect(c.state.panel, LessonPanel.none);
    expect(c.state.playing, isTrue);
    c.debugTick();
    expect(
      c.state.panel,
      LessonPanel.none,
      reason: 'answered checks do not repeat',
    );
    await c.close();
  });

  test('rewatch jumps back and asks the check again later', () async {
    final c = await loaded();
    c.seek(const Duration(minutes: 7, seconds: 10));
    c.debugTick();
    c.rewatch();
    expect(c.state.position, const Duration(minutes: 4, seconds: 12));
    expect(c.state.panel, LessonPanel.none);
    expect(c.state.checksRight, 0);
    expect(c.state.completedChecks, isEmpty);
    await c.close();
  });

  test('break reminder after 40 minutes; snooze adds 5 minutes', () async {
    final c = await loaded();
    for (var i = 0; i < 60; i++) {
      c.debugTick();
    }
    expect(c.state.breakStatus, BreakStatus.prompt);
    expect(c.state.playing, isFalse);
    expect(c.state.breakLeft, const Duration(minutes: 5));

    c.snoozeBreak();
    expect(c.state.breakStatus, BreakStatus.none);
    expect(c.state.nextBreakAt, const Duration(minutes: 45));
    expect(c.state.playing, isTrue);
    await c.close();
  });

  test('cannot play while a panel or break is open', () async {
    final c = await loaded();
    c.openAsk(mode: DoubtInputMode.typed);
    c.play();
    expect(c.state.playing, isFalse);
    await c.close();
  });

  test('reaching the end completes the lesson', () async {
    final c = await loaded();
    c.seek(const Duration(hours: 1));
    expect(c.state.position, const Duration(minutes: 11, seconds: 30));
    expect(c.state.completed, isTrue);
    expect(c.state.playing, isFalse);
    await c.close();
  });

  blocTest<LessonSummaryCubit, LoadState<LessonSummary>>(
    'summary loads',
    build: () => LessonSummaryCubit(
      lessonId: DemoLessons.reflectionId,
      lessons: MockLessonRepository(latency: Duration.zero),
    ),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.status, LoadStatus.success);
      expect(c.state.data!.checksRight, 2);
      expect(c.state.data!.upNext!.id, DemoLessons.planeMirrorsId);
    },
  );
}
