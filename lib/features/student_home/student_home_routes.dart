import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';
import 'package:sahajpath_app/features/student_home/presentation/bloc/home_cubit.dart';
import 'package:sahajpath_app/features/student_home/presentation/pages/home_page.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Home tab root. The router opens the child app only with a chosen child.
RouteBase homeTabRoute() => GoRoute(
  path: Routes.home,
  builder: (context, _) => BlocProvider(
    create: (_) => HomeCubit(
      sl<HomeRepository>(),
      context.read<ActiveStudentCubit>().state!.id,
    )..load(),
    child: const HomePage(),
  ),
);
