import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/notifications/notifications_injection.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/achievements_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/interests_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/my_profile_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/notifications_page.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// The router only opens these with an active child (see resolveRedirect).
String _studentId(BuildContext context) =>
    context.read<ActiveStudentCubit>().state?.id ?? '';

List<RouteBase> studentAccountRoutes() => [
  GoRoute(
    path: Routes.myProfile,
    builder: (context, _) => BlocProvider(
      create: (_) => AccountProfileCubit(
        sl<StudentAccountRepository>(),
        _studentId(context),
      )..load(),
      child: const MyProfilePage(),
    ),
  ),
  GoRoute(
    path: Routes.myInterests,
    builder: (context, _) => BlocProvider(
      create: (_) =>
          InterestsCubit(sl<StudentAccountRepository>(), _studentId(context))
            ..load(),
      child: const InterestsPage(),
    ),
  ),
  GoRoute(
    path: Routes.achievements,
    builder: (context, _) => BlocProvider(
      create: (_) =>
          AchievementsCubit(sl<StudentAccountRepository>(), _studentId(context))
            ..load(),
      child: const AchievementsPage(),
    ),
  ),
  GoRoute(
    path: Routes.notifications,
    builder: (context, _) => BlocProvider(
      create: (_) => AccountNotificationsCubit(
        sl<StudentAccountRepository>(),
        _studentId(context),
      )..load(),
      // Reloads when a push arrives in the foreground or a tapped push is marked read.
      child: ReloadOnInboxChange(
        signal: inboxRefreshSignal(sl),
        onRefresh: (context) =>
            context.read<AccountNotificationsCubit>().load(),
        child: const NotificationsPage(),
      ),
    ),
  ),
];
