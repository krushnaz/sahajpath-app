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

/// Parent app → Reports tab: child switcher (families with more than one child), latest weekly
/// report, this week's daily reports and the saved (stored) reports.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: LoadStateView<ReportsOverviewCubit, ReportsTabData>(
          skeleton: SkeletonLayout.list,
          // The title stays pinned; filters and reports scroll under it.
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TabTitle(
                title: ParentReportsStrings.reportsTitle,
                subtitle: ParentReportsStrings.childLine(
                  data.overview.childName,
                  data.overview.grade,
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => context.read<ReportsOverviewCubit>().load(),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    children: [
                      if (data.showChildSwitcher) ...[
                        Padding(
                          padding: AppSpacing.pagePadding,
                          child: _ChildSwitcher(data: data),
                        ),
                        Gap.sm,
                      ],
                      Padding(
                        padding: AppSpacing.pagePadding,
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          children: [
                            _chip(
                              context,
                              data,
                              ReportFilter.all,
                              ParentReportsStrings.filterAll,
                            ),
                            _chip(
                              context,
                              data,
                              ReportFilter.daily,
                              ParentReportsStrings.filterDaily,
                            ),
                            _chip(
                              context,
                              data,
                              ReportFilter.weekly,
                              ParentReportsStrings.filterWeekly,
                            ),
                          ],
                        ),
                      ),
                      Gap.md,
                      Padding(
                        padding: AppSpacing.pagePadding,
                        child: _content(data),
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

  Widget _chip(
    BuildContext context,
    ReportsTabData data,
    ReportFilter filter,
    String label,
  ) => SelectChip(
    label: label,
    dense: true,
    selected: data.filter == filter,
    onTap: () => context.read<ReportsOverviewCubit>().setFilter(filter),
  );

  Widget _content(ReportsTabData data) {
    final filter = data.filter;
    final overview = data.overview;
    final week = overview.latestWeek;
    final childId = data.selectedChildId;
    final history = data.history;
    final children = <Widget>[
      if (filter.showsWeekly)
        if (week != null)
          _WeekBanner(week: week, childId: childId)
        else
          const Text(ParentReportsStrings.noWeeklyYet),
      if (filter.showsDaily) ...[
        if (filter.showsWeekly) Gap.lg,
        Overline(ParentReportsStrings.thisWeek, color: AppColors.textSubtle),
        Gap.sm,
        if (overview.days.isEmpty)
          const EmptyView(
            icon: Icons.description_outlined,
            title: ParentReportsStrings.noReportsYet,
            body: ParentReportsStrings.noReportsBody,
          ),
        for (final day in overview.days) ...[
          _DayRow(day: day, childId: childId),
          Gap.sm,
        ],
      ],
      Gap.lg,
      Overline(ParentReportsStrings.savedReports, color: AppColors.textSubtle),
      Gap.sm,
      if (history == null)
        Text(ParentReportsStrings.historyFailed, style: AppText.caption)
      else if (history.isEmpty)
        Text(ParentReportsStrings.noSavedReports, style: AppText.caption)
      else
        for (final report in history) ...[_SavedRow(report: report), Gap.sm],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// One chip per child; shown only when the family has more than one child.
class _ChildSwitcher extends StatelessWidget {
  const _ChildSwitcher({required this.data});

  final ReportsTabData data;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: ParentReportsStrings.chooseChild,
      container: true,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final child in data.children)
            SelectChip(
              key: ValueKey('report-child-${child.id}'),
              label: child.name,
              selected: child.id == data.selectedChildId,
              onTap: () =>
                  context.read<ReportsOverviewCubit>().selectChild(child.id),
            ),
        ],
      ),
    );
  }
}

/// A stored report in the history list.
class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.report});

  final StoredReport report;

  @override
  Widget build(BuildContext context) {
    final weekly = report.type == StoredReportType.weekly;
    return AppCard(
      onTap: () => context.push(Routes.storedReport(report.id)),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          IconTile(
            icon: weekly ? Icons.description_rounded : Icons.today_rounded,
            color: weekly ? AppColors.warning : AppColors.primary,
            background: AppColors.primaryTint,
            size: 44,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weekly
                      ? ParentReportsStrings.savedWeeklyTitle(report)
                      : ParentReportsStrings.savedDailyTitle(report),
                  style: AppText.labelSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  ParentReportsStrings.savedLine(report),
                  style: AppText.caption,
                ),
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

class _WeekBanner extends StatelessWidget {
  const _WeekBanner({required this.week, required this.childId});

  final WeeklyReportSummary week;
  final String? childId;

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
          // Wraps on narrow phones instead of overflowing.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              CompactFilledButton(
                label: ParentReportsStrings.openReport,
                onPressed: () => context.push(
                  _withChild(Routes.weeklyReport(week.id), childId),
                ),
              ),
              CompactOutlinedButton(
                label: ParentReportsStrings.pdf,
                icon: Icons.download_rounded,
                onPressed: week.pdfAvailable
                    ? () => context.push(
                        _withChild(Routes.weeklyPdf(week.id), childId),
                      )
                    : () => showServerPendingMessage(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day, required this.childId});

  final DailyReportSummary day;
  final String? childId;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () =>
          context.push(_withChild(Routes.dailyReport(day.id), childId)),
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

/// Adds `?child=` so the opened report is for the selected child.
String _withChild(String location, String? childId) => childId == null
    ? location
    : '$location?child=${Uri.encodeQueryComponent(childId)}';
