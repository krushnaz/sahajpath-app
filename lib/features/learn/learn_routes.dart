import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/navigator_keys.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/learn/domain/repositories/learn_repository.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/chapter_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/learn_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/search_page.dart';
import 'package:sahajpath_app/features/learn/presentation/pages/subject_page.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

String _studentId(BuildContext context) =>
    context.read<ActiveStudentCubit>().state!.id;

/// Learn tab: /learn, /learn/search, /learn/subject/:subjectId (with bottom nav) and
/// /learn/subject/:subjectId/chapter/:chapterId (full screen, above the nav).
RouteBase learnTabRoute() => GoRoute(
  path: Routes.learn,
  builder: (context, _) => BlocProvider(
    create: (_) =>
        LearnCubit(sl<LearnRepository>(), _studentId(context))..load(),
    child: const LearnPage(),
  ),
  routes: [
    GoRoute(
      path: 'search',
      builder: (context, state) => BlocProvider(
        create: (_) => SearchCubit(sl<LearnRepository>(), _studentId(context)),
        child: SearchPage(initialQuery: state.uri.queryParameters['q'] ?? ''),
      ),
    ),
    GoRoute(
      path: 'subject/:subjectId',
      builder: (context, state) => BlocProvider(
        create: (_) => SubjectCubit(
          sl<LearnRepository>(),
          _studentId(context),
          state.pathParameters['subjectId']!,
        )..load(),
        child: const SubjectPage(),
      ),
      routes: [
        GoRoute(
          path: 'chapter/:chapterId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => BlocProvider(
            create: (_) => ChapterCubit(
              sl<LearnRepository>(),
              _studentId(context),
              state.pathParameters['subjectId']!,
              state.pathParameters['chapterId']!,
            )..load(),
            child: const ChapterPage(),
          ),
        ),
      ],
    ),
  ],
);
