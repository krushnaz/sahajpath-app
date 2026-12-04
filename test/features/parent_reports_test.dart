import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';

void main() {
  final repo = MockReportsRepository();

  test('overview loads the latest week and daily rows', () async {
    final cubit = ReportsOverviewCubit(repo);
    await cubit.load();
    final data = cubit.state.data!.overview;
    expect(
      ParentReportsStrings.weekBannerLine(data.latestWeek!),
      '16–22 Nov · 14 h 10 m · avg 76%',
    );
    expect(data.days.map(ParentReportsStrings.dayLine), [
      '1 h 52 m · Quiz 82% · 2 doubts',
      '2 h 40 m · 4 lessons · 1 doubt',
      'Streak paused · reminder sent',
      '3 h 05 m · goal met 🎉',
    ]);
    expect(data.days.first.id, '2026-11-23');
  });

  test('weekly report totals match the design', () async {
    final cubit = WeeklyReportCubit(repo, MockReportsRepository.week47Id);
    await cubit.load();
    final r = cubit.state.data!;
    expect(ParentReportsStrings.studyOfGoal(r), '14 h 10 m of 21 h');
    expect(
      ParentReportsStrings.weekSubtitle(r),
      'Week 47 · 16–22 Nov · 6 of 7 days active',
    );
    expect(ParentReportsStrings.avgScore(r), 'avg 76% · +8%');
    expect(r.pdfFileName, 'Aarav-week-47.pdf');
    expect(r.concepts.first.status, ConceptStatus.needsSupport);
  });

  test('an unknown week fails with NOT_FOUND', () async {
    final cubit = WeeklyReportCubit(repo, 'wk_missing');
    await cubit.load();
    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.failure!.code, 'NOT_FOUND');
  });

  test('duration formatting', () {
    expect(ParentReportsStrings.duration(40), '40 m');
    expect(ParentReportsStrings.duration(185), '3 h 05 m');
  });
}
