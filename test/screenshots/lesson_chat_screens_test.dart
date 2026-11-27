@Tags(['screenshot'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/mock_lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_summary_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/pages/lesson_complete_page.dart';
import 'package:sahajpath_app/features/lesson/presentation/pages/lesson_player_page.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/mock_tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/pages/my_doubts_page.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/pages/tutor_chat_page.dart';

import '../support/screenshot.dart';

void main() {
  final now = DateTime(2026, 11, 23, 18, 30);

  /// Loads a lesson cubit (clock never fires) and applies [setup] inside real async.
  Future<LessonCubit> lesson(
    WidgetTester t, [
    Future<void> Function(LessonCubit c)? setup,
  ]) async {
    late LessonCubit c;
    await t.runAsync(() async {
      c = LessonCubit(
        lessonId: DemoLessons.reflectionId,
        lessons: MockLessonRepository(latency: Duration.zero),
        doubts: MockDoubtRepository(latency: Duration.zero),
        tick: const Duration(hours: 1),
      );
      await c.load();
      await setup?.call(c);
    });
    return c;
  }

  Future<void> shootLesson(
    WidgetTester t,
    String name,
    LessonCubit c, {
    Size size = designSize,
  }) => shoot(
    t,
    name,
    const LessonPlayerPage(),
    size: size,
    providers: [BlocProvider<LessonCubit>(create: (_) => c)],
  );

  testWidgets('12 watch', (t) async {
    await shootLesson(t, '12_lesson_watch', await lesson(t));
  });

  testWidgets('12 ask', (t) async {
    final c = await lesson(t, (c) async {
      c
        ..openAsk()
        ..setDraft('Why are both angles always equal?');
    });
    await shootLesson(t, '12_lesson_ask', c);
  });

  testWidgets('12 understand', (t) async {
    final c = await lesson(t, (c) async {
      c.openAsk();
      await c.submitDoubt('Why are both angles always equal?');
    });
    await shootLesson(t, '12_lesson_understand', c);
  });

  testWidgets('13 quick check', (t) async {
    final c = await lesson(t, (c) async {
      c
        ..seek(const Duration(minutes: 7, seconds: 9))
        ..debugTick()
        ..selectOption(1);
    });
    await shootLesson(t, '13_lesson_quick_check', c);
  });

  testWidgets('13 full screen', (t) async {
    final c = await lesson(t, (c) async => c.setFullscreen(true));
    await shootLesson(t, '13_lesson_fullscreen', c, size: const Size(780, 360));
  });

  testWidgets('17 break reminder', (t) async {
    final c = await lesson(t, (c) async {
      for (var i = 0; i < 60; i++) {
        c.debugTick();
      }
    });
    await shootLesson(t, '17_lesson_break', c);
  });

  testWidgets('17 daily limit', (t) async {
    final c = await lesson(t, (c) async {
      c.openAsk();
      await c.submitDoubt('What is the normal?');
      c
        ..resumeAfterAnswer()
        ..openAsk();
    });
    await shootLesson(t, '17_lesson_daily_limit', c);
  });

  testWidgets('13 lesson complete', (t) async {
    late LessonSummaryCubit c;
    await t.runAsync(() async {
      c = LessonSummaryCubit(
        lessonId: DemoLessons.reflectionId,
        lessons: MockLessonRepository(latency: Duration.zero),
      );
      await c.load();
    });
    await shoot(
      t,
      '13_lesson_complete',
      const LessonCompletePage(autoPlay: false),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<LessonSummaryCubit>(create: (_) => c),
      ],
    );
  });

  testWidgets('17 ask the tutor', (t) async {
    late TutorChatCubit c;
    await t.runAsync(() async {
      c = TutorChatCubit(
        MockTutorChatRepository(latency: Duration.zero, now: () => now),
        now: () => now,
      );
      await c.load();
    });
    await shoot(
      t,
      '17_tutor_chat',
      TutorChatPage(now: () => now),
      providers: [BlocProvider<TutorChatCubit>(create: (_) => c)],
    );
  });

  testWidgets('17 my doubts', (t) async {
    late DoubtHistoryCubit c;
    await t.runAsync(() async {
      c = DoubtHistoryCubit(
        MockTutorChatRepository(latency: Duration.zero, now: () => now),
      );
      await c.load();
    });
    await shoot(
      t,
      '17_my_doubts',
      MyDoubtsPage(now: () => now),
      providers: [BlocProvider<DoubtHistoryCubit>(create: (_) => c)],
    );
  });
}
