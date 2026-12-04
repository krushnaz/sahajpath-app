import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/pages/weekly_report_page.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/widgets/report_widgets.dart';

/// A stored daily or weekly report (Full Step 6), opened from the report history or from the
/// inbox route `/parent/reports/:id`.
class StoredReportPage extends StatelessWidget {
  const StoredReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadStateView<StoredReportCubit, StoredReport>(
      skeleton: SkeletonLayout.detail,
      builder: (context, report) => switch ((report.daily, report.weekly)) {
        (final daily?, _) => _DailyView(report: report, data: daily),
        (_, final weekly?) => WeeklyReportView(
          report: weekly,
          stored: report,
          onDownload: () => openReportPdf(context, report),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// Opens the PDF of a stored report: "coming soon" while the server has none (also on 404).
///
/// The app has no URL-launcher package, so an available PDF's short-lived link is copied for the
/// parent to open in a browser.
// TODO(full-step-6): open the link with url_launcher (or download it) once that package is approved.
Future<void> openReportPdf(BuildContext context, StoredReport report) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String message) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  if (!report.pdfAvailable) return say(ParentReportsStrings.pdfComingSoon);
  final result = await context.read<StoredReportCubit>().pdfLink();
  final link = result.link;
  if (link == null) {
    final failure = result.failure;
    return say(
      failure?.statusCode == 404 || failure == null
          ? ParentReportsStrings.pdfComingSoon
          : failure.message,
    );
  }
  await Clipboard.setData(ClipboardData(text: link.url));
  say(ParentReportsStrings.pdfLinkCopied);
}

class _DailyView extends StatelessWidget {
  const _DailyView({required this.report, required this.data});

  final StoredReport report;
  final DailyReportData data;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      topTint: AppColors.headerCream,
      topTintHeight: 110,
      header: PageHeader(
        title: ParentReportsStrings.dayTitle(data.childName),
        subtitle: ParentReportsStrings.daySubtitle(data.date),
      ),
      children: [
        _TimeCard(data: data),
        Gap.sm,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ParentReportsStrings.chaptersStudied,
                style: AppText.label.copyWith(fontWeight: FontWeight.w700),
              ),
              if (data.chapters.isEmpty) ...[
                Gap.xs,
                Text(ParentReportsStrings.noChapters, style: AppText.bodySmall),
              ],
              for (final chapter in data.chapters) ...[
                Gap.xs,
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                    Gap.xs,
                    Expanded(
                      child: Text(
                        chapter,
                        style: AppText.bodySmall.copyWith(color: AppColors.ink),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (data.results.isNotEmpty) ...[
          Gap.sm,
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ParentReportsStrings.results,
                  style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                ),
                for (final r in data.results) ...[
                  Gap.xs,
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.title,
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '${r.percent}%',
                        style: AppText.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: r.percent >= 60
                              ? AppColors.successDark
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        Gap.sm,
        ReportHomeworkCard(homework: report.homework),
        if (report.weakTopics.isNotEmpty) ...[
          Gap.sm,
          ReportTopicsCard(topics: report.weakTopics),
        ],
        if (report.tip.isNotEmpty) ...[Gap.sm, ReportTipCallout(report.tip)],
      ],
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({required this.data});

  final DailyReportData data;

  @override
  Widget build(BuildContext context) {
    final goal = data.goalMinutes;
    final progress = goal <= 0 ? 0.0 : (data.minutes / goal).clamp(0.0, 1.0);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ParentReportsStrings.studyTime,
                  style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                ParentReportsStrings.minutesOfGoal(data.minutes, goal),
                style: AppText.labelSmall.copyWith(
                  color: data.goalMet
                      ? AppColors.successDark
                      : AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Gap.sm,
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceMuted,
              color: data.goalMet ? AppColors.success : AppColors.primary,
            ),
          ),
          Gap.sm,
          Text(ParentReportsStrings.dayCounts(data), style: AppText.caption),
        ],
      ),
    );
  }
}
