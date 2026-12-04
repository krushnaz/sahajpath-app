import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/reports_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/stored_report_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/weekly_pdf_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/weekly_report_page.dart';

/// Parent app → Reports tab root.
RouteBase parentReportsTabRoute() => GoRoute(
  path: Routes.parentReports,
  builder: (_, _) => BlocProvider(
    create: (_) => sl<ReportsOverviewCubit>()..load(),
    child: const ReportsPage(),
  ),
);

/// Full-screen report routes (no bottom navigation). `?child=` picks the child (the Reports
/// tab passes the selected one); without it the child of the last overview is used.
List<RouteBase> parentReportsRoutes() => [
  GoRoute(
    path: Routes.weeklyReportPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => sl<WeeklyReportCubit>(
        param1: state.pathParameters['weekId']!,
        param2: state.uri.queryParameters['child'],
      )..load(),
      child: const WeeklyReportPage(),
    ),
  ),
  GoRoute(
    path: Routes.weeklyPdfPattern,
    builder: (_, state) => BlocProvider(
      create: (_) => sl<WeeklyReportCubit>(
        param1: state.pathParameters['weekId']!,
        param2: state.uri.queryParameters['child'],
      )..load(),
      child: const WeeklyPdfPage(),
    ),
  ),
  GoRoute(
    path: Routes.storedReportPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          sl<StoredReportCubit>(param1: state.pathParameters['reportId']!)
            ..load(),
      child: const StoredReportPage(),
    ),
  ),
];
