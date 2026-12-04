import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/shells/app_shells.dart';
import 'package:sahajpath_app/core/routing/back_navigation.dart';
import 'package:sahajpath_app/core/routing/navigator_keys.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/assignments/assignments_routes.dart';
import 'package:sahajpath_app/features/digital_blackboard/digital_blackboard_routes.dart';
import 'package:sahajpath_app/features/authentication/authentication_routes.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/child_setup/child_setup_routes.dart';
import 'package:sahajpath_app/features/learn/learn_routes.dart';
import 'package:sahajpath_app/features/lesson/lesson_routes.dart';
import 'package:sahajpath_app/features/onboarding/onboarding_routes.dart';
import 'package:sahajpath_app/features/onboarding/presentation/bloc/intro_cubit.dart';
import 'package:sahajpath_app/features/parent_dashboard/parent_dashboard_routes.dart';
import 'package:sahajpath_app/features/parent_payments/parent_payments_routes.dart';
import 'package:sahajpath_app/features/parent_reports/parent_reports_routes.dart';
import 'package:sahajpath_app/features/parent_settings/parent_settings_routes.dart';
import 'package:sahajpath_app/features/practice/practice_routes.dart';
import 'package:sahajpath_app/features/profile_selection/profile_selection_routes.dart';
import 'package:sahajpath_app/features/progress/progress_routes.dart';
import 'package:sahajpath_app/features/student_account/student_account_routes.dart';
import 'package:sahajpath_app/features/student_home/student_home_routes.dart';
import 'package:sahajpath_app/features/student_profile/student_profile_routes.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/tutor_chat_routes.dart';
import 'package:sahajpath_app/features/tutor_intro/tutor_intro_routes.dart';

/// Rebuilds router redirects whenever any of the given cubits emits.
class _CubitRefresh extends ChangeNotifier {
  _CubitRefresh(List<StateStreamable<Object?>> sources) {
    for (final source in sources) {
      _subscriptions.add(source.stream.listen((_) => notifyListeners()));
    }
  }

  final _subscriptions = <StreamSubscription<Object?>>[];

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

/// Pure redirect rule, exposed for unit tests. It is the single source of access control in
/// the client (the backend still authorises every request):
///
/// * unknown session → splash
/// * signed out → welcome carousel (first launch) or phone login
/// * parent → profile chooser; may open parent-only and child-app routes (child app needs a
///   chosen child)
/// * child (PIN session) → child app only; parent routes redirect to home
String? resolveRedirect({
  required String location,
  required SessionState session,
  required bool hasActiveStudent,
  required bool hasSeenIntro,
}) {
  final signedOutRoute = Routes.signedOutRoutes.contains(location);
  switch (session.status) {
    case SessionStatus.unknown:
      return location == Routes.splash ? null : Routes.splash;
    case SessionStatus.unauthenticated:
      if (signedOutRoute) {
        return location == Routes.welcome || hasSeenIntro
            ? null
            : Routes.welcome;
      }
      return hasSeenIntro ? Routes.login : Routes.welcome;
    case SessionStatus.authenticated:
      final isParent = session.session!.isParent;
      if (location == Routes.splash || signedOutRoute) {
        return isParent ? Routes.profiles : Routes.home;
      }
      if (!isParent &&
          Routes.matchesPrefix(location, Routes.parentOnlyPrefixes)) {
        return Routes.home;
      }
      if (Routes.matchesPrefix(location, Routes.childAppPrefixes) &&
          !hasActiveStudent) {
        return isParent ? Routes.profiles : Routes.login;
      }
      return null;
  }
}

GoRouter createRouter(
  SessionCubit session,
  ActiveStudentCubit activeStudent,
  IntroCubit intro,
) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    refreshListenable: _CubitRefresh([session, activeStudent, intro]),
    redirect: (context, state) => resolveRedirect(
      location: state.matchedLocation,
      session: session.state,
      hasActiveStudent: activeStudent.state != null,
      hasSeenIntro: intro.state,
    ),
    routes: [
      // Root shell: applies the app-wide Back rule (back_navigation.dart) to every screen.
      ShellRoute(
        builder: (_, _, child) => BackToHomeScope(child: child),
        routes: _appRoutes(),
      ),
    ],
  );
}

List<RouteBase> _appRoutes() => [
  ...onboardingRoutes(),
  ...authRoutes(),
  ...childSetupRoutes(),
  ...profileSelectionRoutes(),
  ...tutorIntroRoutes(),

  // Child app with bottom navigation.
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => StudentShell(shell: shell),
    branches: [
      StatefulShellBranch(routes: [homeTabRoute()]),
      StatefulShellBranch(routes: [learnTabRoute()]),
      StatefulShellBranch(routes: [practiceTabRoute()]),
      StatefulShellBranch(routes: [progressTabRoute()]),
    ],
  ),
  ...lessonRoutes(),
  ...practiceRoutes(),
  ...progressRoutes(),
  ...homeworkRoutes(),
  ...tutorChatRoutes(),
  ...studentAccountRoutes(),
  ...digitalBlackboardRoutes(),
  ...studentProfileRoutes(),

  // Parent app with bottom navigation.
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => ParentShell(shell: shell),
    branches: [
      StatefulShellBranch(routes: [parentHomeTabRoute()]),
      StatefulShellBranch(routes: [parentReportsTabRoute()]),
      StatefulShellBranch(routes: [parentAlertsTabRoute()]),
      StatefulShellBranch(routes: [parentSettingsTabRoute()]),
    ],
  ),
  ...parentDashboardRoutes(),
  ...parentReportsRoutes(),
  ...parentSettingsRoutes(),
  ...parentHomeworkRoutes(),
  ...parentPaymentsRoutes(),
];
