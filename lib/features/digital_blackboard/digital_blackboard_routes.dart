import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/bloc/board_cubits.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/pages/board_replay_page.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/pages/my_boards_page.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Child app → "My boards" and one board's replay (full screen, from the child's profile).
List<RouteBase> digitalBlackboardRoutes() => [
  GoRoute(
    path: Routes.myBoards,
    builder: (_, _) => BlocProvider(
      create: (_) => BoardSessionsCubit(
        sl<BoardSessionRepository>(),
        sl<ActiveStudentCubit>().state?.id ?? '',
      )..load(),
      child: const MyBoardsPage(),
    ),
  ),
  GoRoute(
    path: Routes.boardReplayPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => BoardReplayCubit(
        sl<BoardSessionRepository>(),
        sl<ActiveStudentCubit>().state?.id ?? '',
        state.pathParameters['sessionId']!,
      )..load(),
      child: const BoardReplayPage(),
    ),
  ),
];
