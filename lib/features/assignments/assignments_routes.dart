import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignment_cubits.dart';
import 'package:sahajpath_app/features/assignments/presentation/pages/homework_page.dart';
import 'package:sahajpath_app/features/assignments/presentation/pages/parent_homework_page.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Child app → all homework (full screen).
List<RouteBase> homeworkRoutes() => [
  GoRoute(
    path: Routes.homework,
    builder: (_, _) => BlocProvider(
      create: (_) => AssignmentsCubit(
        sl<AssignmentRepository>(),
        sl<ActiveStudentCubit>().state?.id ?? '',
      )..load(),
      child: const HomeworkPage(),
    ),
  ),
];

/// Parent app → one child's homework (full screen).
List<RouteBase> parentHomeworkRoutes() => [
  GoRoute(
    path: Routes.parentHomeworkPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => AssignmentsCubit(
        sl<AssignmentRepository>(),
        state.pathParameters['studentId']!,
      )..load(),
      child: ParentHomeworkPage(
        childName: state.uri.queryParameters['name'] ?? '',
      ),
    ),
  ),
];
