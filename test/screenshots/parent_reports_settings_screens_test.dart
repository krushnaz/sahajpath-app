@Tags(['screenshot'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/reports_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/weekly_pdf_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/weekly_report_page.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/mock_parent_settings_repository.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/child_profile_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/delete_account_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/parent_settings_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/privacy_page.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

import '../support/screenshot.dart';

void main() {
  final reports = MockReportsRepository();
  final settings = MockParentSettingsRepository();
  final students = ListStudents(MockStudentRepository());

  /// Loads a cubit for real (outside fake time) before the screen is pumped.
  Future<C> loaded<C extends LoadCubit<Object?>>(
    WidgetTester t,
    C cubit,
  ) async {
    await t.runAsync(cubit.load);
    return cubit;
  }

  Future<void> shootLoaded<C extends LoadCubit<Object?>>(
    WidgetTester t,
    String name,
    Widget page,
    C cubit,
  ) async {
    final c = await loaded(t, cubit);
    await shoot(
      t,
      name,
      page,
      providers: [
        ...demoSessionProviders(),
        BlocProvider<C>.value(value: c),
      ],
    );
  }

  testWidgets(
    '21 reports',
    (t) => shootLoaded(
      t,
      '21_reports',
      const ReportsPage(),
      ReportsOverviewCubit(reports),
    ),
  );
  testWidgets(
    '21 weekly report',
    (t) => shootLoaded(
      t,
      '21_weekly_report',
      const WeeklyReportPage(),
      WeeklyReportCubit(reports, MockReportsRepository.week47Id),
    ),
  );
  testWidgets(
    '21 weekly pdf',
    (t) => shootLoaded(
      t,
      '21_weekly_pdf',
      const WeeklyPdfPage(),
      WeeklyReportCubit(reports, MockReportsRepository.week47Id),
    ),
  );
  testWidgets(
    '21 settings',
    (t) => shootLoaded(
      t,
      '21_settings',
      const ParentSettingsPage(),
      ParentSettingsCubit(settings, students),
    ),
  );
  testWidgets(
    '22 child profile',
    (t) => shootLoaded(
      t,
      '22_child_profile',
      const ChildProfilePage(),
      ChildProfileCubit(settings, students, DemoStudents.aarav.id),
    ),
  );
  testWidgets(
    '22 privacy',
    (t) => shootLoaded(
      t,
      '22_privacy',
      const PrivacyPage(),
      PrivacyCubit(settings, students),
    ),
  );
  testWidgets('22 delete account', (t) async {
    final cubit = DeleteAccountCubit(settings, students);
    await t.runAsync(cubit.load);
    cubit.setConfirmText('DELETE');
    await shoot(
      t,
      '22_delete_account',
      const DeleteAccountPage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<DeleteAccountCubit>.value(value: cubit),
      ],
    );
  });
}
