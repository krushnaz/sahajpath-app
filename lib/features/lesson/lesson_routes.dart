import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_summary_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/pages/lesson_complete_page.dart';
import 'package:sahajpath_app/features/lesson/presentation/pages/lesson_player_page.dart';

/// Lesson player and "Lesson complete" (full screen, above the bottom navigation).
List<RouteBase> lessonRoutes() => [
  GoRoute(
    path: Routes.lessonPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          sl<LessonCubit>(param1: state.pathParameters['lessonId']!)..load(),
      child: const LessonPlayerPage(),
    ),
  ),
  GoRoute(
    path: Routes.lessonCompletePattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          sl<LessonSummaryCubit>(param1: state.pathParameters['lessonId']!)
            ..load(),
      child: const LessonCompletePage(),
    ),
  ),
];
