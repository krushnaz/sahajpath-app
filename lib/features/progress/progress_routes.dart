import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/concepts_page.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/progress_page.dart';
import 'package:sahajpath_app/features/progress/presentation/pages/today_plan_page.dart';

/// Progress tab. Concepts is nested so the bottom navigation stays visible.
RouteBase progressTabRoute() => GoRoute(
  path: Routes.progress,
  builder: (_, _) => BlocProvider(
    create: (_) => ProgressCubit(sl<ProgressRepository>())..load(),
    child: const ProgressPage(),
  ),
  routes: [
    GoRoute(
      // Relative to /progress → /progress/concepts/:subjectId (Routes.conceptsPattern).
      path: 'concepts/:subjectId',
      builder: (_, state) => BlocProvider(
        create: (_) => ConceptsCubit(
          sl<ProgressRepository>(),
          state.pathParameters['subjectId']!,
        )..load(),
        child: const ConceptsPage(),
      ),
    ),
  ],
);

/// Full-screen progress routes (no bottom navigation).
List<RouteBase> progressRoutes() => [
  GoRoute(
    path: Routes.todayPlan,
    builder: (_, _) => BlocProvider(
      create: (_) => TodayPlanCubit(sl<ProgressRepository>())..load(),
      child: const TodayPlanPage(),
    ),
  ),
];
