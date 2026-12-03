@Tags(['screenshot'])
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/mock_parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/daily_report_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/evening_summary_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/parent_alerts_page.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/pages/parent_home_page.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/mock_student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/achievements_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/interests_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/my_profile_page.dart';
import 'package:sahajpath_app/features/student_account/presentation/pages/notifications_page.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

import '../support/screenshot.dart';

void main() {
  final students = MockStudentRepository();
  final account = MockStudentAccountRepository(students);
  final parent = MockParentDashboardRepository(students);
  final aarav = DemoStudents.aarav.id;

  /// Loads the cubit with real timers before the frame is captured.
  Future<C> loaded<C extends LoadCubit<Object?>>(
    WidgetTester t,
    C cubit,
  ) async {
    await t.runAsync(cubit.load);
    return cubit;
  }

  testWidgets('18 my profile', (t) async {
    final cubit = await loaded(t, AccountProfileCubit(account, aarav));
    await shoot(
      t,
      '18_my_profile',
      const MyProfilePage(),
      providers: [
        ...demoSessionProviders(),
        BlocProvider<AccountProfileCubit>.value(value: cubit),
      ],
    );
  });

  testWidgets('18 interests', (t) async {
    final cubit = InterestsCubit(account, aarav);
    await t.runAsync(cubit.load);
    await shoot(
      t,
      '18_interests',
      const InterestsPage(),
      providers: [BlocProvider<InterestsCubit>.value(value: cubit)],
    );
  });

  testWidgets('18 achievements', (t) async {
    final cubit = await loaded(t, AchievementsCubit(account, aarav));
    await shoot(
      t,
      '18_achievements',
      const AchievementsPage(),
      providers: [BlocProvider<AchievementsCubit>.value(value: cubit)],
    );
  });

  testWidgets('18 notifications', (t) async {
    final cubit = await loaded(t, AccountNotificationsCubit(account, aarav));
    await shoot(
      t,
      '18_notifications',
      const NotificationsPage(),
      providers: [BlocProvider<AccountNotificationsCubit>.value(value: cubit)],
    );
  });

  testWidgets('20 evening summary', (t) async {
    final cubit = await loaded(t, EveningSummaryCubit(parent));
    await shoot(
      t,
      '20_evening_summary',
      const EveningSummaryPage(),
      providers: [BlocProvider<EveningSummaryCubit>.value(value: cubit)],
    );
  });

  testWidgets('20 parent home', (t) async {
    final cubit = await loaded(
      t,
      ParentHomeCubit(parent, ListStudents(students)),
    );
    await shoot(
      t,
      '20_parent_home',
      const ParentHomePage(),
      providers: [BlocProvider<ParentHomeCubit>.value(value: cubit)],
    );
  });

  testWidgets('20 daily report', (t) async {
    final cubit = await loaded(
      t,
      DailyReportCubit(
        parent,
        ListStudents(students),
        studentId: aarav,
        date: MockParentDashboardRepository.demoToday,
      ),
    );
    await shoot(
      t,
      '20_daily_report',
      const DailyReportPage(),
      providers: [BlocProvider<DailyReportCubit>.value(value: cubit)],
    );
  });

  testWidgets('20 alerts', (t) async {
    final cubit = await loaded(t, ParentAlertsCubit(parent));
    await shoot(
      t,
      '20_alerts',
      const ParentAlertsPage(),
      providers: [BlocProvider<ParentAlertsCubit>.value(value: cubit)],
    );
  });
}
