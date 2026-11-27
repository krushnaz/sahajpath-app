import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/pages/enter_pin_page.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/pages/profiles_page.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/students_cubit.dart';

List<RouteBase> profileSelectionRoutes() => [
  GoRoute(
    path: Routes.profiles,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<StudentsCubit>()..load(),
      child: const ProfilesPage(),
    ),
  ),
  GoRoute(
    path: Routes.enterPinPattern,
    builder: (_, state) => EnterPinRoute(
      studentId: state.pathParameters['studentId']!,
      student: state.extra is Student ? state.extra! as Student : null,
    ),
  ),
];
