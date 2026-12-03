@Tags(['screenshot'])
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/learn/data/repositories/mock_learn_repository.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/chapter_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/learn_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/search_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/subject_page.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/mock_home_repository.dart';
import 'package:sahajpath_app/features/student_home/presentation/bloc/home_cubit.dart';
import 'package:sahajpath_app/features/student_home/presentation/pages/home_page.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/mock_warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/starting_point_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/tutor_hello_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/warmup_intro_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/warmup_quiz_page.dart';

import '../support/screenshot.dart';

const _child = DemoStudents.aarav;

/// Runs a mock-repository call outside the fake clock.
Future<T> real<T>(WidgetTester t, Future<T> Function() call) async =>
    (await t.runAsync(call)) as T;

void main() {
  final warmup = MockWarmupRepository();
  final learn = MockLearnRepository();

  // ── Meet the tutor (page 10) ────────────────────────────────────────────────
  testWidgets(
    '10 hello',
    (t) => shoot(
      t,
      '10_tutor_hello',
      const TutorHelloPage(),
      providers: demoSessionProviders(),
    ),
  );

  testWidgets('10 warm-up intro', (t) async {
    final data = await real(t, () => warmup.subjects(_child.id));
    final cubit = WarmupIntroCubit(warmup, _child)
      ..emit(LoadState.success(data));
    await shoot(
      t,
      '10_warmup_intro',
      const WarmupIntroPage(),
      providers: [BlocProvider<WarmupIntroCubit>.value(value: cubit)],
    );
  });

  Future<WarmupQuizCubit> quiz(WidgetTester t, {required bool checked}) async {
    final questions = await real(t, () => warmup.questions(_child));
    final cubit = WarmupQuizCubit(warmup, _child)
      ..emit(
        WarmupQuizState(
          status: checked ? QuizStatus.checked : QuizStatus.answering,
          questions: questions,
          index: 2,
          selected: 1,
        ),
      );
    return cubit;
  }

  testWidgets('10 question', (t) async {
    final cubit = await quiz(t, checked: false);
    await shoot(
      t,
      '10_warmup_question',
      const WarmupQuizPage(),
      providers: [BlocProvider<WarmupQuizCubit>.value(value: cubit)],
    );
  });

  testWidgets('10 feedback', (t) async {
    final cubit = await quiz(t, checked: true);
    await shoot(
      t,
      '10_warmup_feedback',
      const WarmupQuizPage(),
      providers: [BlocProvider<WarmupQuizCubit>.value(value: cubit)],
    );
  });

  testWidgets('10 starting point', (t) async {
    final data = await real(t, () => warmup.startingPoint(_child.id));
    final cubit = StartingPointCubit(warmup, _child)
      ..emit(LoadState.success(data));
    await shoot(
      t,
      '10_starting_point',
      const StartingPointPage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<StartingPointCubit>.value(value: cubit),
      ],
    );
  });

  // ── Home & learn (page 11, 19) ──────────────────────────────────────────────
  testWidgets('11 home', (t) async {
    final repo = MockHomeRepository();
    final overview = await real(t, () => repo.overview(_child.id));
    final cubit = HomeCubit(repo, _child.id)
      ..emit(
        LoadState.success(
          HomeView(overview: overview, period: GreetingPeriod.evening),
        ),
      );
    await shoot(
      t,
      '11_home',
      const HomePage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<HomeCubit>.value(value: cubit),
      ],
    );
  });

  testWidgets('11 learn', (t) async {
    final overview = await real(t, () => learn.overview(_child.id));
    final cubit = LearnCubit(learn, _child.id)
      ..emit(LearnState(status: LearnStatus.success, overview: overview));
    await shoot(
      t,
      '11_learn',
      const LearnPage(),
      providers: [BlocProvider<LearnCubit>.value(value: cubit)],
    );
  });

  testWidgets('11 chapters', (t) async {
    final data = await real(t, () => learn.subject(_child.id, 'science'));
    final cubit = SubjectCubit(learn, _child.id, 'science')
      ..emit(LoadState.success(data));
    await shoot(
      t,
      '11_chapters',
      const SubjectPage(),
      providers: [BlocProvider<SubjectCubit>.value(value: cubit)],
    );
  });

  testWidgets('11 chapter', (t) async {
    final data = await real(
      t,
      () => learn.chapter(_child.id, 'science', 'science-ch4'),
    );
    final cubit = ChapterCubit(learn, _child.id, 'science', 'science-ch4')
      ..emit(LoadState.success(data));
    await shoot(
      t,
      '11_chapter',
      const ChapterPage(),
      providers: [BlocProvider<ChapterCubit>.value(value: cubit)],
    );
  });

  testWidgets('19 search', (t) async {
    final results = await real(t, () => learn.search(_child.id, 'reflection'));
    final cubit = SearchCubit(learn, _child.id)
      ..emit(SearchState(query: 'reflection', results: results));
    await shoot(
      t,
      '19_search',
      const SearchPage(initialQuery: 'reflection'),
      providers: [BlocProvider<SearchCubit>.value(value: cubit)],
    );
  });

  testWidgets('19 offline', (t) async {
    final downloads = await real(t, () => learn.downloads(_child.id));
    final cubit = LearnCubit(learn, _child.id)
      ..emit(LearnState(status: LearnStatus.offline, downloads: downloads));
    await shoot(
      t,
      '19_offline',
      const LearnPage(),
      providers: [BlocProvider<LearnCubit>.value(value: cubit)],
    );
  });
}
