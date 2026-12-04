import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/notifications/notifications_injection.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/daily_report_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/evening_summary_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/parent_alerts_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/parent_home_page.dart';

/// Parent Home tab.
RouteBase parentHomeTabRoute() => GoRoute(
  path: Routes.parentHome,
  builder: (_, _) => BlocProvider(
    create: (_) =>
        ParentHomeCubit(sl<ParentDashboardRepository>(), sl())..load(),
    child: const ParentHomePage(),
  ),
);

/// Parent Alerts tab.
RouteBase parentAlertsTabRoute() => GoRoute(
  path: Routes.parentAlerts,
  builder: (_, _) => BlocProvider(
    create: (_) => ParentAlertsCubit(sl<ParentDashboardRepository>())..load(),
    // Reloads when a push arrives in the foreground or a tapped push is marked read.
    child: ReloadOnInboxChange(
      signal: inboxRefreshSignal(sl),
      onRefresh: (context) => context.read<ParentAlertsCubit>().load(),
      child: const ParentAlertsPage(),
    ),
  ),
);

/// Full-screen parent routes (no bottom navigation).
List<RouteBase> parentDashboardRoutes() => [
  GoRoute(
    path: Routes.eveningSummary,
    builder: (_, _) => BlocProvider(
      create: (_) =>
          EveningSummaryCubit(sl<ParentDashboardRepository>())..load(),
      child: const EveningSummaryPage(),
    ),
  ),
  GoRoute(
    // /parent/report/day/2026-11-23?child=stu_aarav ; without ?child the first child is shown.
    path: Routes.dailyReportPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => DailyReportCubit(
        sl<ParentDashboardRepository>(),
        sl(),
        studentId: state.uri.queryParameters['child'],
        date:
            DateTime.tryParse(state.pathParameters['date'] ?? '') ??
            DateTime.now(),
      )..load(),
      child: const DailyReportPage(),
    ),
  ),
];
