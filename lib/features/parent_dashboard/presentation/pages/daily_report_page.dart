import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/widgets/parent_widgets.dart';

/// "Aarav's day": the 8 PM daily report.
class DailyReportPage extends StatelessWidget {
  const DailyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LoadStateView<DailyReportCubit, DailyReport>(
        skeleton: SkeletonLayout.detail,
        builder: (context, report) => _ReportBody(report: report),
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});

  final DailyReport report;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    // Back and download stay pinned at the top while the illustrated report scrolls under them.
    final topBar = Row(
      children: [
        const AppBackButton(),
        const Spacer(),
        CircleIconButton(
          icon: Icons.download_for_offline_outlined,
          tooltip: ParentDashboardStrings.downloadTooltip,
          onPressed: () => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(ParentDashboardStrings.downloadNotReady),
              ),
            ),
        ),
      ],
    );
    return Stack(
      children: [
        IllustratedScaffold(
          illustration: AppAssets.dailyReport,
          headerColor: AppColors.headerCream,
          headerHeight: height * 0.36,
          illustrationAlignment: const Alignment(0, 0.6),
          tags: [
            if (report.sentAtLabel.isNotEmpty)
              PositionedTag(
                left: AppSpacing.page,
                top: 64,
                child: FloatingTag(
                  label: ParentDashboardStrings.sentAt(report.sentAtLabel),
                  angle: 3 * math.pi / 180,
                  leading: const Icon(
                    Icons.notifications_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                ),
              ),
          ],
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccentHeadline([
                ParentDashboardStrings.dayTitle(report.childName),
                ParentDashboardStrings.day,
              ]),
              const SizedBox(height: 4),
              Text(
                ParentDashboardStrings.dayLine(
                  report.date,
                  report.studiedMinutes,
                  report.goalMinutes,
                ),
                style: AppText.bodySmall.copyWith(fontSize: 15),
              ),
              Gap.md,
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: MiniStat(
                        icon: Icons.watch_later_rounded,
                        color: AppColors.primary,
                        value: ParentDashboardStrings.duration(
                          report.studiedMinutes,
                        ),
                        label: ParentDashboardStrings.studied,
                      ),
                    ),
                    Gap.xs,
                    Expanded(
                      child: MiniStat(
                        icon: Icons.checklist_rounded,
                        color: AppColors.success,
                        value: report.quizScorePercent == null
                            ? '—'
                            : '${report.quizScorePercent}%',
                        label: ParentDashboardStrings.quiz,
                      ),
                    ),
                    Gap.xs,
                    Expanded(
                      child: MiniStat(
                        icon: Icons.chat_bubble_rounded,
                        color: AppColors.warning,
                        value: report.doubts == null ? '—' : '${report.doubts}',
                        label: ParentDashboardStrings.doubts,
                      ),
                    ),
                  ],
                ),
              ),
              Gap.lg,
              Semantics(
                header: true,
                child: Text(
                  ParentDashboardStrings.whatLearnt(report.childName),
                  style: AppText.title,
                ),
              ),
              Gap.sm,
              if (report.learnt.isEmpty)
                Text(
                  ParentDashboardStrings.nothingLearnt,
                  style: AppText.bodySmall,
                )
              else
                for (final item in report.learnt)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: AppColors.success,
                        ),
                        Gap.sm,
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppText.labelSmall.copyWith(fontSize: 15),
                          ),
                        ),
                        Text(item.detail, style: AppText.caption),
                      ],
                    ),
                  ),
              if (report.tip case final tip?) ...[
                Gap.xs,
                Callout(
                  color: AppColors.primaryTint,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.light_rounded,
                        color: AppColors.primaryBright,
                        size: 22,
                      ),
                      Gap.sm,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ParentDashboardStrings.tonightsTip,
                              style: AppText.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tip,
                              style: AppText.bodySmall.copyWith(
                                color: AppColors.ink,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          left: AppSpacing.page,
          right: AppSpacing.page,
          top: MediaQuery.paddingOf(context).top + AppSpacing.xs,
          child: topBar,
        ),
      ],
    );
  }
}
