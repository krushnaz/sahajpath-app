import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';

/// Demo reports for Aarav, week 47 (16–22 Nov 2026), matching the approved design.
class MockReportsRepository implements ReportsRepository {
  static const _latency = Duration(milliseconds: 250);
  static const week47Id = 'wk_2026_47';

  static final _week47 = WeeklyReport(
    id: week47Id,
    childName: 'Aarav',
    grade: 6,
    board: 'CBSE',
    weekNumber: 47,
    start: DateTime(2026, 11, 16),
    end: DateTime(2026, 11, 22),
    // 14 h 10 m in total; goal met on Wednesday and Friday, missed Saturday.
    days: [
      DayStudy(date: DateTime(2026, 11, 16), minutes: 140),
      DayStudy(date: DateTime(2026, 11, 17), minutes: 70),
      DayStudy(date: DateTime(2026, 11, 18), minutes: 190),
      DayStudy(date: DateTime(2026, 11, 19), minutes: 110),
      DayStudy(date: DateTime(2026, 11, 20), minutes: 185),
      DayStudy(date: DateTime(2026, 11, 21), minutes: 0),
      DayStudy(date: DateTime(2026, 11, 22), minutes: 155),
    ],
    goalMinutesPerDay: 180,
    avgScorePercent: 76,
    scoreChangePercent: 8,
    scores: const [
      TestScore(title: 'Reflection quiz', percent: 82),
      TestScore(title: 'Fractions homework', percent: 80),
      TestScore(title: 'Hindi · Chapter 3 test', percent: 45),
    ],
    concepts: const [
      ConceptToRevise(
        name: 'Lateral inversion',
        subject: 'Science',
        status: ConceptStatus.needsSupport,
      ),
      ConceptToRevise(
        name: 'Sandhi',
        subject: 'Hindi vyakaran',
        status: ConceptStatus.needsSupport,
        weekLabel: 'Hindi vyakaran — sandhi',
      ),
      ConceptToRevise(
        name: 'Decimals',
        subject: 'Maths',
        status: ConceptStatus.practising,
      ),
    ],
    pdfPageCount: 3,
    pdfSizeKb: 412,
  );

  @override
  Future<ReportsOverview> overview() async {
    await Future<void>.delayed(_latency);
    return ReportsOverview(
      childName: 'Aarav',
      grade: 6,
      latestWeek: WeeklyReportSummary(
        id: week47Id,
        weekNumber: 47,
        start: _week47.start,
        end: _week47.end,
        studyMinutes: _week47.studyMinutes,
        avgScorePercent: _week47.avgScorePercent,
      ),
      days: [
        DailyReportSummary(
          date: DateTime(2026, 11, 23),
          studied: true,
          studyMinutes: 112,
          quizPercent: 82,
          doubts: 2,
        ),
        DailyReportSummary(
          date: DateTime(2026, 11, 22),
          studied: true,
          studyMinutes: 160,
          lessons: 4,
          doubts: 1,
        ),
        DailyReportSummary(
          date: DateTime(2026, 11, 21),
          studied: false,
          reminderSent: true,
        ),
        DailyReportSummary(
          date: DateTime(2026, 11, 20),
          studied: true,
          studyMinutes: 185,
          goalMet: true,
        ),
      ],
    );
  }

  @override
  Future<WeeklyReport> weeklyReport(String weekId) async {
    await Future<void>.delayed(_latency);
    if (weekId != week47Id) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'This report is not available.',
        statusCode: 404,
      );
    }
    return _week47;
  }
}
