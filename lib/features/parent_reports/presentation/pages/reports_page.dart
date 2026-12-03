import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/widgets/report_widgets.dart';

enum _ReportFilter { all, daily, weekly }

/// Parent app → Reports tab: latest weekly report and this week's daily reports.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  var _filter = _ReportFilter.all;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: LoadStateView<ReportsOverviewCubit, ReportsOverview>(
          skeleton: SkeletonLayout.list,
          // The title stays pinned; filters and reports scroll under it.
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TabTitle(
                title: ParentReportsStrings.reportsTitle,
                subtitle: ParentReportsStrings.childLine(
                  data.childName,
                  data.grade,
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => context.read<ReportsOverviewCubit>().load(),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    children: [
                      Padding(
                        padding: AppSpacing.pagePadding,
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          children: [
                            _chip(
                              _ReportFilter.all,
                              ParentReportsStrings.filterAll,
                            ),
                            _chip(
                              _ReportFilter.daily,
                              ParentReportsStrings.filterDaily,
                            ),
                            _chip(
                              _ReportFilter.weekly,
                              ParentReportsStrings.filterWeekly,
                            ),
                          ],
                        ),
                      ),
                      Gap.md,
                      Padding(
                        padding: AppSpacing.pagePadding,
                        child: _content(context, data),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(_ReportFilter filter, String label) => SelectChip(
    label: label,
    dense: true,
    selected: _filter == filter,
    onTap: () => setState(() => _filter = filter),
  );

  Widget _content(BuildContext context, ReportsOverview data) {
    final showWeekly = _filter != _ReportFilter.daily;
    final showDaily = _filter != _ReportFilter.weekly;
    final week = data.latestWeek;
    final children = <Widget>[
      if (showWeekly)
        if (week != null)
          _WeekBanner(week: week)
        else
          const Text(ParentReportsStrings.noWeeklyYet),
      if (showDaily) ...[
        if (showWeekly) Gap.lg,
        Overline(ParentReportsStrings.thisWeek, color: AppColors.textSubtle),
        Gap.sm,
        if (data.days.isEmpty)
          const EmptyView(
            icon: Icons.description_outlined,
            title: ParentReportsStrings.noReportsYet,
            body: ParentReportsStrings.noReportsBody,
          ),
        for (final day in data.days) ...[_DayRow(day: day), Gap.sm],
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _WeekBanner extends StatelessWidget {
  const _WeekBanner({required this.week});

  final WeeklyReportSummary week;

  @override
  Widget build(BuildContext context) {
    return Callout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(
                icon: Icons.description_rounded,
                color: AppColors.warning,
                background: AppColors.surface,
                size: 44,
              ),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ParentReportsStrings.weekReady(week.weekNumber),
                      style: AppText.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ParentReportsStrings.weekBannerLine(week),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap.md,
          Row(
            children: [
              CompactFilledButton(
                label: ParentReportsStrings.openReport,
                onPressed: () => context.push(Routes.weeklyReport(week.id)),
              ),
              Gap.sm,
              CompactOutlinedButton(
                label: ParentReportsStrings.pdf,
                icon: Icons.download_rounded,
                onPressed: () => context.push(Routes.weeklyPdf(week.id)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day});

  final DailyReportSummary day;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(Routes.dailyReport(day.id)),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Column(
              children: [
                Text(
                  ParentReportsStrings.weekdayShort(day.date),
                  style: AppText.overline.copyWith(fontSize: 10),
                ),
                Text(
                  '${day.date.day}',
                  style: AppText.title.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  day.studied
                      ? ParentReportsStrings.dailyReport
                      : ParentReportsStrings.noStudy,
                  style: AppText.labelSmall,
                ),
                const SizedBox(height: 2),
                Text(ParentReportsStrings.dayLine(day), style: AppText.caption),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 20,
            color: AppColors.textSubtle,
          ),
        ],
      ),
    );
  }
}
