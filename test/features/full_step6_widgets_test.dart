import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/reports_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/stored_report_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/parent_settings_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

Widget _app(Widget page, List<BlocProvider> providers) => MultiBlocProvider(
  providers: providers,
  child: MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(path: '/:rest(.*)', builder: (_, _) => const SizedBox()),
      ],
    ),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
  ),
);

Future<void> _phone(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1080, 2340)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Smoke tests for the Full Step 6 screens (demo data).
void main() {
  final reports = MockReportsRepository();
  final students = ListStudents(MockStudentRepository());

  testWidgets('Reports tab: child switcher and saved reports', (tester) async {
    await _phone(tester);
    final cubit = ReportsOverviewCubit(reports, students);
    await tester.pumpWidget(
      _app(const ReportsPage(), [
        BlocProvider<ReportsOverviewCubit>(create: (_) => cubit..load()),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('report-child-stu_anya')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('report-child-stu_anya')));
    await tester.pumpAndSettle();
    expect(cubit.state.data!.overview.childName, 'Anya');
    expect(find.text('Anya · Class 3'), findsOneWidget);
    await tester.ensureVisible(find.text('Daily report · 23 Nov'));
    await tester.pumpAndSettle();
    expect(find.text('Daily report · 23 Nov'), findsOneWidget);
  });

  for (final id in [
    MockReportsRepository.storedDailyId,
    MockReportsRepository.storedWeeklyId,
  ]) {
    testWidgets('stored report $id renders with its tip', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(
        _app(const StoredReportPage(), [
          BlocProvider<StoredReportCubit>(
            create: (_) => StoredReportCubit(reports, id)..load(),
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(ParentReportsStrings.tip), 200);
      expect(find.text(ParentReportsStrings.homework), findsOneWidget);
    });
  }

  testWidgets('Settings: report preferences and a child schedule', (
    tester,
  ) async {
    await _phone(tester);
    final cubit = ParentSettingsCubit(MockParentSettingsRepository(), students);
    await tester.pumpWidget(
      _app(const ParentSettingsPage(), [
        BlocProvider<ParentSettingsCubit>(create: (_) => cubit..load()),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('7:30 PM'), findsOneWidget);
    expect(find.text('Every Sunday'), findsOneWidget);
    expect(find.text('9 PM – 7 AM'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('schedule-stu_anya')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-stu_anya')));
    await tester.pumpAndSettle();
    expect(
      find.text(ParentSettingsStrings.scheduleTitle('Anya')),
      findsOneWidget,
    );
    await tester.tap(find.text('45 min'));
    await tester.pump();
    await tester.ensureVisible(find.text(ParentSettingsStrings.save));
    await tester.tap(find.text(ParentSettingsStrings.save));
    await tester.pumpAndSettle();
    expect(cubit.state.data!.settings.schedules.last.dailyGoalMinutes, 45);
    expect(find.text(ParentSettingsStrings.saved), findsOneWidget);
  });
}
