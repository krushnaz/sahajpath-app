import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/lesson_resume_store.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/mock_lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';

void main() {
  LessonCubit cubit(LessonResumeStore store) => LessonCubit(
    lessonId: DemoLessons.reflectionId,
    lessons: MockLessonRepository(latency: Duration.zero),
    doubts: MockDoubtRepository(latency: Duration.zero),
    tick: const Duration(hours: 1),
    resume: store,
  );

  test('reopening a lesson continues where the child stopped', () async {
    final store = MemoryLessonResumeStore();
    final first = cubit(store);
    await first.load();
    final start = first.state.position;
    for (var i = 0; i < 30; i++) {
      first.debugTick();
    }
    first.pause();
    final stoppedAt = first.state.position;
    expect(stoppedAt, start + const Duration(seconds: 30));
    await first.close(); // leaves the screen

    final again = cubit(store);
    await again.load(autoplay: false);
    expect(again.state.position, stoppedAt);
    await again.close();
  });

  test('a finished lesson starts from the beginning next time', () async {
    final store = MemoryLessonResumeStore();
    final c = cubit(store);
    await c.load(autoplay: false);
    c.seek(c.state.lesson!.duration);
    expect(c.state.completed, isTrue);
    await c.close();
    expect(store.positionOf(DemoLessons.reflectionId), isNull);
  });
}
