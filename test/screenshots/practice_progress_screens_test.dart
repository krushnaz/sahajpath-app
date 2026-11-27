@Tags(['screenshot'])
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/practice/data/repositories/mock_practice_repositories.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/test_attempt_cubit.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/answer_review_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/practice_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_attempt_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_checking_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_intro_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_result_page.dart';
import 'package:sahajpath_app/features/progress/data/repositories/mock_progress_repository.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/concepts_page.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/progress_page.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/today_plan_page.dart';

import '../support/screenshot.dart';

// Seeded cubits: render a fixed state without waiting on repository latency.

class _Practice extends PracticeCubit {
  _Practice(PracticeOverview data) : super(MockPracticeRepository()) {
    emit(LoadState.success(data));
  }
  @override
  Future<void> load() async {}
}

class _Intro extends TestIntroCubit {
  _Intro() : super(MockTestRepository(), DemoTests.reflectionQuiz) {
    emit(const LoadState.success(MockTestRepository.reflectionQuiz));
  }
  @override
  Future<void> load() async {}
}

class _Attempt extends TestAttemptCubit {
  _Attempt(TestAttemptState seed)
    : super(
        MockTestRepository(),
        DemoTests.reflectionQuiz,
        autoStartTimer: false,
      ) {
    emit(seed);
  }
  @override
  Future<void> load() async {}
}

class _Checking extends CheckingCubit {
  _Checking(MarkingProgress progress)
    : super(MockTestRepository(), DemoTests.reflectionQuiz) {
    emit(CheckingState(progress: progress));
  }
  @override
  void start() {}
}

class _Result extends TestResultCubit {
  _Result() : super(MockTestRepository(), DemoTests.reflectionQuiz) {
    emit(const LoadState.success(MockTestRepository.demoResult));
  }
  @override
  Future<void> load() async {}
}

class _Review extends AnswerReviewCubit {
  _Review() : super(MockTestRepository(), DemoTests.reflectionQuiz, 'q9') {
    emit(const LoadState.success(MockTestRepository.demoReviewQ9));
  }
  @override
  Future<void> load() async {}
}

class _Progress extends ProgressCubit {
  _Progress() : super(MockProgressRepository()) {
    emit(const LoadState.success(MockProgressRepository.demoOverview));
  }
  @override
  Future<void> load() async {}
}

class _Concepts extends ConceptsCubit {
  _Concepts() : super(MockProgressRepository(), 'science') {
    emit(const LoadState.success(MockProgressRepository.demoScienceConcepts));
  }
  @override
  Future<void> load() async {}
}

class _Today extends TodayPlanCubit {
  _Today() : super(MockProgressRepository()) {
    emit(const LoadState.success(MockProgressRepository.demoTodayPlan));
  }
  @override
  Future<void> load() async {}
}

void main() {
  const paper = MockTestRepository.reflectionQuiz;

  testWidgets(
    '14 practice',
    (t) => shoot(
      t,
      '14_practice',
      const PracticePage(),
      providers: [
        BlocProvider<PracticeCubit>(
          create: (_) => _Practice(MockPracticeRepository.demo),
        ),
      ],
    ),
  );

  testWidgets(
    '19 practice all caught up',
    (t) => shoot(
      t,
      '19_practice_caught_up',
      const PracticePage(),
      providers: [
        BlocProvider<PracticeCubit>(
          create: (_) => _Practice(MockPracticeRepository.demoCaughtUp),
        ),
      ],
    ),
  );

  testWidgets(
    '14 test intro',
    (t) => shoot(
      t,
      '14_test_intro',
      const TestIntroPage(),
      providers: [BlocProvider<TestIntroCubit>(create: (_) => _Intro())],
    ),
  );

  testWidgets(
    '14 timed mcq',
    (t) => shoot(
      t,
      '14_test_mcq',
      const TestAttemptPage(),
      providers: [
        BlocProvider<TestAttemptCubit>(
          create: (_) => _Attempt(
            const TestAttemptState(
              status: AttemptStatus.inProgress,
              paper: paper,
              index: 3,
              answers: {'q1': '0', 'q2': '1', 'q4': '1'},
              flagged: {'q3'},
              remaining: Duration(minutes: 12, seconds: 48),
            ),
          ),
        ),
      ],
    ),
  );

  testWidgets(
    '14 written answer',
    (t) => shoot(
      t,
      '14_test_written',
      const TestAttemptPage(),
      providers: [
        BlocProvider<TestAttemptCubit>(
          create: (_) => _Attempt(
            const TestAttemptState(
              status: AttemptStatus.inProgress,
              paper: paper,
              index: 8,
              answers: {
                'q1': '0',
                'q2': '1',
                'q4': '1',
                'q5': '1',
                'q6': '0',
                'q7': '2',
                'q8': '1',
                'q9':
                    'We see our image because light from us hits the mirror and '
                    'bounces back into our eyes. The image is the same size',
              },
              flagged: {'q3'},
              remaining: Duration(seconds: 58),
            ),
          ),
        ),
      ],
    ),
  );

  testWidgets(
    '15 checking',
    (t) => shoot(
      t,
      '15_checking',
      const TestCheckingPage(),
      providers: [
        BlocProvider<CheckingCubit>(
          create: (_) => _Checking(
            const MarkingProgress(
              mcqMarked: 8,
              mcqTotal: 8,
              writtenRead: 0,
              writtenTotal: 2,
              textbookMatched: false,
              chapterLabel: 'Ch 4',
              done: false,
            ),
          ),
        ),
      ],
    ),
  );

  testWidgets(
    '15 result',
    (t) => shoot(
      t,
      '15_result',
      const TestResultPage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<TestResultCubit>(create: (_) => _Result()),
      ],
    ),
  );

  testWidgets(
    '15 answer review',
    (t) => shoot(
      t,
      '15_answer_review',
      const AnswerReviewPage(),
      providers: [BlocProvider<AnswerReviewCubit>(create: (_) => _Review())],
    ),
  );

  testWidgets(
    '16 progress',
    (t) => shoot(
      t,
      '16_progress',
      const ProgressPage(),
      providers: [BlocProvider<ProgressCubit>(create: (_) => _Progress())],
    ),
  );

  testWidgets(
    '16 concepts',
    (t) => shoot(
      t,
      '16_concepts',
      const ConceptsPage(),
      providers: [BlocProvider<ConceptsCubit>(create: (_) => _Concepts())],
    ),
  );

  testWidgets(
    '16 today plan',
    (t) => shoot(
      t,
      '16_today_plan',
      const TodayPlanPage(),
      providers: [BlocProvider<TodayPlanCubit>(create: (_) => _Today())],
    ),
  );
}
