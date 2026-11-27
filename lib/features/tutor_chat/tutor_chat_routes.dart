import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/pages/my_doubts_page.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/pages/tutor_chat_page.dart';

/// "Ask the tutor" chat and "My doubts" (full screen, above the bottom navigation).
List<RouteBase> tutorChatRoutes() => [
  GoRoute(
    path: Routes.tutorChat,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<TutorChatCubit>()..load(),
      child: const TutorChatPage(),
    ),
  ),
  GoRoute(
    path: Routes.myDoubts,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<DoubtHistoryCubit>()..load(),
      child: const MyDoubtsPage(),
    ),
  ),
];
