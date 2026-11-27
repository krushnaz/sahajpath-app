import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/test_attempt_cubit.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/answer_review_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/practice_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_attempt_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_checking_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_intro_page.dart';
import 'package:sahajpath_app/features/practice/presentation/pages/test_result_page.dart';

/// Practice tab root (inside the child app's bottom navigation).
RouteBase practiceTabRoute() => GoRoute(
  path: Routes.practice,
  builder: (_, _) => BlocProvider(
    create: (_) => PracticeCubit(sl<PracticeRepository>())..load(),
    child: const PracticePage(),
  ),
);

/// Test flow, full screen: intro → attempt → checking → result → answer review.
List<RouteBase> practiceRoutes() => [
  GoRoute(
    path: Routes.testIntroPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          TestIntroCubit(sl<TestRepository>(), _testId(state))..load(),
      child: const TestIntroPage(),
    ),
  ),
  GoRoute(
    path: Routes.testAttemptPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          TestAttemptCubit(sl<TestRepository>(), _testId(state))..load(),
      child: const TestAttemptPage(),
    ),
  ),
  GoRoute(
    path: Routes.testCheckingPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          CheckingCubit(sl<TestRepository>(), _testId(state))..start(),
      child: const TestCheckingPage(),
    ),
  ),
  GoRoute(
    path: Routes.testResultPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          TestResultCubit(sl<TestRepository>(), _testId(state))..load(),
      child: const TestResultPage(),
    ),
  ),
  GoRoute(
    path: Routes.answerReviewPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => AnswerReviewCubit(
        sl<TestRepository>(),
        _testId(state),
        state.pathParameters['questionId']!,
      )..load(),
      child: const AnswerReviewPage(),
    ),
  ),
];

String _testId(GoRouterState state) => state.pathParameters['testId']!;
