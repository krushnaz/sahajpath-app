import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/edit_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/pages/edit_student_page.dart';

const _notFound = Failure(
  code: 'NOT_FOUND',
  message: 'This profile is not available.',
  statusCode: 404,
);

/// Edit-profile screens: the child's own (`/me/edit`) and a parent editing one of their
/// children (`/parent/child/:id/edit`). Only the parent's own children are listed, so another
/// family's id is "not found".
List<RouteBase> studentProfileRoutes() => [
  GoRoute(
    path: Routes.editMyProfile,
    builder: (context, _) {
      final active = context.read<ActiveStudentCubit>();
      return _editPage(active, () async => active.state ?? (throw _notFound));
    },
  ),
  GoRoute(
    path: Routes.childProfileEditPattern,
    builder: (context, state) {
      final id = state.pathParameters['studentId']!;
      return _editPage(context.read<ActiveStudentCubit>(), () async {
        final students = await sl<ListStudents>()();
        return students.where((s) => s.id == id).firstOrNull ??
            (throw _notFound);
      });
    },
  ),
];

Widget _editPage(
  ActiveStudentCubit active,
  Future<Student> Function() loadStudent,
) => MultiBlocProvider(
  providers: [
    BlocProvider(
      create: (_) => EditStudentCubit(
        loadStudent: loadStudent,
        updateStudent: sl<UpdateStudent>(),
        activeStudent: active,
      )..load(),
    ),
    BlocProvider(create: (_) => sl<SetupOptionsCubit>()..load()),
  ],
  child: const EditStudentPage(),
);
