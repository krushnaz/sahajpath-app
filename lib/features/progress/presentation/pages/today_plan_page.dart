import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';

/// Today's plan: tasks in order, the one in progress highlighted with "Resume".
class TodayPlanPage extends StatelessWidget {
  const TodayPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<TodayPlanCubit, TodayPlan>(
        skeleton: SkeletonLayout.list,
        builder: (context, plan) => _TodayPlanView(plan: plan),
      ),
    );
  }
}

class _TodayPlanView extends StatelessWidget {
  const _TodayPlanView({required this.plan});

  final TodayPlan plan;

  void _open(BuildContext context, PlanItem item) {
    final target = item.targetId;
    if (target == null) return;
    switch (item.kind) {
      case PlanItemKind.video:
      case PlanItemKind.revision:
        context.push(Routes.lesson(target));
      case PlanItemKind.practice:
      case PlanItemKind.homework:
        context.push(
          item.state == PlanItemState.done
              ? Routes.testResult(target)
              : Routes.testIntro(target),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    // The page header stays pinned on its tinted bar; the summary and plan scroll under it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: AppColors.primarySoft,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: PageHeader(
              title: ProgressStrings.todayTitle,
              subtitle: plan.dateLabel,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.sheet),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: AppSpacing.pagePadding,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ProgressStrings.doneOf(
                                    plan.completed,
                                    plan.total,
                                  ),
                                  style: AppText.headline,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ProgressStrings.minutesLeft(
                                    plan.minutesLeft,
                                    plan.goalHours,
                                  ),
                                  style: AppText.bodySmall,
                                ),
                                Gap.sm,
                                InfoPill(
                                  label: ProgressStrings.studiedToday(
                                    ProgressStrings.hoursMinutes(
                                      plan.studiedToday,
                                    ),
                                  ),
                                  emoji: '⏱️',
                                  background: AppColors.primary,
                                  foreground: Colors.white,
                                ),
                              ],
                            ),
                          ),
                          ProgressRing(
                            value: plan.percent / 100,
                            size: 66,
                            strokeWidth: 7,
                            trackColor: AppColors.surface,
                            label: '${plan.percent}%',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in plan.items) ...[
                      _PlanTile(item: item, onTap: () => _open(context, item)),
                      Gap.xs,
                    ],
                    if (plan.breakTip != null) ...[
                      Gap.xxs,
                      Callout(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              color: AppColors.warning,
                              size: 22,
                            ),
                            Gap.sm,
                            Expanded(
                              child: Text(
                                plan.breakTip!,
                                style: AppText.bodySmall.copyWith(
                                  color: AppColors.ink,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.item, required this.onTap});

  final PlanItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = item.state == PlanItemState.done;
    final current = item.state == PlanItemState.current;
    final (icon, color) = switch (item.kind) {
      PlanItemKind.video => (Icons.play_arrow_rounded, AppColors.success),
      PlanItemKind.practice => (Icons.checklist_rounded, AppColors.success),
      PlanItemKind.homework => (Icons.checklist_rounded, AppColors.warning),
      PlanItemKind.revision => (Icons.history_rounded, AppColors.warning),
    };
    final tileColor = current ? AppColors.primary : color;
    return AppCard(
      selected: current,
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconTile(
            icon: icon,
            color: tileColor,
            size: 40,
            background: current
                ? AppColors.surface
                : tileColor.withValues(alpha: 0.12),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: AppText.labelSmall.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: done ? AppColors.textMuted : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.detail,
                  style: AppText.caption.copyWith(
                    fontSize: 13,
                    color: current ? AppColors.primary : AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
          if (done)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
              size: 22,
            )
          else if (current)
            PillButton(label: ProgressStrings.resume, onPressed: onTap)
          else if (item.durationLabel != null)
            Text(item.durationLabel!, style: AppText.caption),
        ],
      ),
    );
  }
}
