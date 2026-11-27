import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/starting_point_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/tutor_hello_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/warmup_intro_page.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/pages/warmup_quiz_page.dart';

/// Meet the tutor: hello → warm-up intro → questions → starting point.
/// The router only opens these with a chosen child, so the active student is non-null.
List<RouteBase> tutorIntroRoutes() => [
  GoRoute(path: Routes.tutorHello, builder: (_, _) => const TutorHelloPage()),
  GoRoute(
    path: Routes.warmupIntro,
    builder: (context, _) => BlocProvider(
      create: (_) => WarmupIntroCubit(
        sl<WarmupRepository>(),
        context.read<ActiveStudentCubit>().state!,
      )..load(),
      child: const WarmupIntroPage(),
    ),
  ),
  GoRoute(
    path: Routes.warmupQuiz,
    builder: (context, _) => BlocProvider(
      create: (_) => WarmupQuizCubit(
        sl<WarmupRepository>(),
        context.read<ActiveStudentCubit>().state!,
      )..load(),
      child: const WarmupQuizPage(),
    ),
  ),
  GoRoute(
    path: Routes.startingPoint,
    builder: (context, _) => BlocProvider(
      create: (_) => StartingPointCubit(
        sl<WarmupRepository>(),
        context.read<ActiveStudentCubit>().state!,
      )..load(),
      child: const StartingPointPage(),
    ),
  ),
];
