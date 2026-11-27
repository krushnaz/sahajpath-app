import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/mock_warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';

class _FailingRepo extends MockWarmupRepository {
  @override
  Future<List<WarmupQuestion>> questions(Student child) async =>
      throw const Failure.network();
}

void main() {
  const child = DemoStudents.aarav;

  test('questions are personalised with the child name', () async {
    final questions = await MockWarmupRepository().questions(child);
    expect(questions, hasLength(14));
    expect(questions[2].prompt, startsWith('Aarav hit 3 fours'));
    expect(questions[2].personalisedFor, 'cricket');
  });

  blocTest<WarmupQuizCubit, WarmupQuizState>(
    'load emits answering with all questions',
    build: () => WarmupQuizCubit(MockWarmupRepository(), child),
    act: (c) => c.load(),
    wait: const Duration(milliseconds: 300),
    verify: (c) {
      expect(c.state.status, QuizStatus.answering);
      expect(c.state.questions, hasLength(14));
      expect(c.state.index, 0);
    },
  );

  blocTest<WarmupQuizCubit, WarmupQuizState>(
    'load failure is surfaced',
    build: () => WarmupQuizCubit(_FailingRepo(), child),
    act: (c) => c.load(),
    verify: (c) => expect(c.state.status, QuizStatus.failure),
  );

  test('select, check, next until finished; answers are recorded', () async {
    final repo = MockWarmupRepository();
    final cubit = WarmupQuizCubit(repo, child);
    await cubit.load();
    // Check needs a selection.
    await cubit.check();
    expect(cubit.state.status, QuizStatus.answering);

    final q0 = cubit.state.question!;
    cubit.select(q0.correctIndex);
    await cubit.check();
    expect(cubit.state.status, QuizStatus.checked);
    expect(cubit.state.isCorrect, isTrue);
    expect(repo.answers[q0.id], q0.correctIndex);

    cubit.next();
    expect(cubit.state.index, 1);
    expect(cubit.state.selected, isNull);

    await cubit.notSure();
    expect(cubit.state.unsure, isTrue);
    expect(cubit.state.isCorrect, isFalse);
    expect(repo.answers.containsKey(cubit.state.question!.id), isTrue);

    while (!cubit.state.isLast) {
      cubit.next();
      await cubit.notSure();
    }
    cubit.next();
    expect(cubit.state.status, QuizStatus.finished);
    await cubit.close();
  });

  test('a wrong answer stays wrong after checking', () async {
    final cubit = WarmupQuizCubit(MockWarmupRepository(), child);
    await cubit.load();
    final wrong = (cubit.state.question!.correctIndex + 1) % 4;
    cubit.select(wrong);
    await cubit.check();
    expect(cubit.state.isCorrect, isFalse);
    cubit.select(cubit.state.question!.correctIndex);
    expect(cubit.state.selected, wrong);
    await cubit.close();
  });

  test('intro and starting point load', () async {
    final repo = MockWarmupRepository();
    final intro = WarmupIntroCubit(repo, child);
    await intro.load();
    expect(intro.state.status, LoadStatus.success);
    expect(intro.state.data!.map((s) => s.questionCount), [5, 5, 4]);

    final result = StartingPointCubit(repo, child);
    await result.load();
    expect(result.state.data!.subjects, hasLength(3));
  });
}
