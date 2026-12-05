import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/widgets/report_widgets.dart';

/// "Aarav's week" from the live weekly view (Step 1): study time chart, test scores and
/// concepts to revise.
class WeeklyReportPage extends StatelessWidget {
  const WeeklyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadStateView<WeeklyReportCubit, WeeklyReport>(
      skeleton: SkeletonLayout.detail,
      builder: (context, report) => WeeklyReportView(
        report: report,
        onDownload: report.pdfAvailable
            ? () => context.push(Routes.weeklyPdf(report.id))
            : () => _sayUseSaved(context),
      ),
    );
  }
}

void _sayUseSaved(BuildContext context) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    const SnackBar(content: Text(ParentReportsStrings.shareFromSaved)),
  );

/// The weekly report layout, fed either by the live view or by a stored WEEKLY report
/// ([stored] adds the tip, homework and topics that need support).
class WeeklyReportView extends StatelessWidget {
  const WeeklyReportView({
    super.key,
    required this.report,
    required this.onDownload,
    this.onShare,
    this.stored,
  });

  final WeeklyReport report;
  final VoidCallback onDownload;

  /// Null on the live week view (no PDF file there): Share explains where to find it.
  final VoidCallback? onShare;
  final StoredReport? stored;

  @override
  Widget build(BuildContext context) {
    final stored = this.stored;
    return AppPage(
      topTint: AppColors.headerMint,
      topTintHeight: 110,
      header: PageHeader(
        title: ParentReportsStrings.weekTitle(report.childName),
        subtitle: ParentReportsStrings.weekSubtitle(report),
      ),
      bottom: Row(
        children: [
          CircleIconButton(
            icon: Icons.share_outlined,
            tooltip: ParentReportsStrings.share,
            size: 52,
            onPressed: onShare ?? () => _sayUseSaved(context),
          ),
          Gap.sm,
          CompactFilledButton(
            label: ParentReportsStrings.downloadPdf,
            icon: Icons.download_rounded,
            height: AppSizes.buttonHeight,
            onPressed: onDownload,
          ),
        ],
      ),
      children: [
        _StudyTimeCard(report: report),
        Gap.sm,
        _ScoresCard(report: report),
        Gap.sm,
        _ConceptsCard(report: report),
        if (stored != null) ...[
          Gap.sm,
          ReportHomeworkCard(homework: stored.homework),
          if (stored.weakTopics.isNotEmpty) ...[
            Gap.sm,
            ReportTopicsCard(topics: stored.weakTopics),
          ],
          if (stored.tip.isNotEmpty) ...[Gap.sm, ReportTipCallout(stored.tip)],
        ],
      ],
    );
  }
}

class _StudyTimeCard extends StatelessWidget {
  const _StudyTimeCard({required this.report});

  final WeeklyReport report;

  @override
  Widget build(BuildContext context) {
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
                ParentReportsStrings.studyOfGoal(report),
                style: AppText.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Gap.lg,
          StudyTimeChart(
            days: report.days,
            goalMinutes: report.goalMinutesPerDay,
            height: 88,
          ),
          Gap.sm,
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xxs,
            children: [
              LegendDot(
                color: AppColors.sun,
                label: ParentReportsStrings.goalPerDay(
                  report.goalMinutesPerDay,
                ),
              ),
              const LegendDot(
                color: AppColors.success,
                label: ParentReportsStrings.goalMet,
              ),
              const LegendDot(
                color: AppColors.borderStrong,
                label: ParentReportsStrings.missed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoresCard extends StatelessWidget {
  const _ScoresCard({required this.report});

  final WeeklyReport report;

  @override
  Widget build(BuildContext context) {
    final up = (report.scoreChangePercent ?? 0) >= 0;
    final trendColor = up ? AppColors.successDark : AppColors.danger;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ParentReportsStrings.testScores,
                  style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: trendColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                ParentReportsStrings.avgScore(report),
                style: AppText.labelSmall.copyWith(
                  color: trendColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          for (final score in report.scores) ...[
            Gap.sm,
            Row(
              children: [
                Expanded(
                  child: Text(
                    score.title,
                    style: AppText.bodySmall.copyWith(color: AppColors.ink),
                  ),
                ),
                Text(
                  '${score.percent}%',
                  style: AppText.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: score.percent >= 60
                        ? AppColors.successDark
                        : AppColors.danger,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ConceptsCard extends StatelessWidget {
  const _ConceptsCard({required this.report});

  final WeeklyReport report;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ParentReportsStrings.conceptsToRevise,
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
          for (final concept in report.concepts) ...[
            Gap.xs,
            Row(
              children: [
                Expanded(
                  child: Text(
                    concept.weekLabel ?? concept.name,
                    style: AppText.bodySmall.copyWith(color: AppColors.ink),
                  ),
                ),
                ConceptStatusBadge(status: concept.status),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
