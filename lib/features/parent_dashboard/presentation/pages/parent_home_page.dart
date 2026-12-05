import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/widgets/dashboard_sections.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/widgets/parent_widgets.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/child_avatar.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// Parent app Home tab: "Namaste, Neha" and the selected child's day.
class ParentHomePage extends StatelessWidget {
  const ParentHomePage({super.key});

  static String reportLink(DateTime date, String studentId) =>
      '${Routes.dailyReport(DateFormat('yyyy-MM-dd').format(date))}?child=$studentId';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<ParentHomeCubit, ParentHomeData>(
        skeleton: SkeletonLayout.dashboard,
        builder: (context, data) => _HomeBody(data: data),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.data});

  final ParentHomeData data;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final selected = data.selected;
    final summary = data.summary;
    // The greeting bar is pinned; the tinted band continues under it and scrolls with the content.
    final header = ColoredBox(
      color: AppColors.primarySoft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          topInset + AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ParentDashboardStrings.dateLong(data.today),
                    style: AppText.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      ParentDashboardStrings.namaste(data.parentName),
                      style: AppText.headline,
                    ),
                  ),
                ],
              ),
            ),
            CircleIconButton(
              icon: Icons.switch_account_rounded,
              tooltip: ParentDashboardStrings.switchToChild,
              onPressed: () => context.go(Routes.profiles),
            ),
            Gap.xs,
            _BellButton(onPressed: () => context.go(Routes.parentAlerts)),
          ],
        ),
      ),
    );
    return Column(
      children: [
        header,
        Expanded(
          child: RefreshIndicator(
            onRefresh: context.read<ParentHomeCubit>().load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: Stack(
                children: [
                  Container(
                    height: 114,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(AppRadius.sheet),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (selected == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 60),
                            child: EmptyView(
                              icon: Icons.child_care_rounded,
                              title: ParentDashboardStrings.noChildren,
                              body: ParentDashboardStrings.noChildrenBody,
                              action: PrimaryButton(
                                label: ParentDashboardStrings.addChild,
                                expand: false,
                                onPressed: () => context.push(Routes.consent),
                              ),
                            ),
                          )
                        else ...[
                          _ChildSwitcher(
                            children: data.children,
                            selectedId: selected.id,
                            onSelect: context
                                .read<ParentHomeCubit>()
                                .selectChild,
                          ),
                          Gap.md,
                          // Homework (Full Step 3): always reachable for the selected child, also
                          // on days with no study summary yet. Not shown in widget tests without DI.
                          if (sl.isRegistered<AssignmentRepository>()) ...[
                            _HomeworkEntry(
                              child: selected,
                              onTap: () => context.push(
                                Routes.parentHomework(
                                  selected.id,
                                  name: selected.name,
                                ),
                              ),
                            ),
                            Gap.md,
                          ],
                          if (summary != null) ...[
                            _TodayCard(
                              child: selected,
                              summary: summary,
                              onTap: () => context.push(
                                ParentHomePage.reportLink(
                                  data.today,
                                  selected.id,
                                ),
                              ),
                            ),
                            if (summary.alert case final alert?) ...[
                              Gap.md,
                              Callout(
                                color: AppColors.dangerTint,
                                onTap: () => context.go(Routes.parentAlerts),
                                child: Row(
                                  children: [
                                    const ToneIcon(
                                      icon: Icons.warning_rounded,
                                      color: AppColors.danger,
                                      background: Colors.white,
                                      size: 48,
                                    ),
                                    Gap.sm,
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            alert.title,
                                            style: AppText.labelSmall.copyWith(
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            alert.body,
                                            style: AppText.caption.copyWith(
                                              fontSize: 13,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: AppColors.inkSoft,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            DashboardSections(
                              childName: selected.name,
                              summary: summary,
                              today: data.today,
                              onAlertTap: () => context.go(Routes.parentAlerts),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Entry to the child's homework: give a practice set, quiz or test.
class _HomeworkEntry extends StatelessWidget {
  const _HomeworkEntry({required this.child, required this.onTap});

  final Student child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const ToneIcon(
            icon: Icons.assignment_rounded,
            color: AppColors.primary,
            size: 40,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AssignmentsStrings.parentEntryTitle,
                  style: AppText.labelSmall.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  AssignmentsStrings.parentEntryBody(child.name),
                  style: AppText.caption.copyWith(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: ParentDashboardStrings.alertsTooltip,
          onPressed: onPressed,
        ),
        Positioned(
          right: 9,
          top: 8,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.danger,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChildSwitcher extends StatelessWidget {
  const _ChildSwitcher({
    required this.children,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Student> children;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final child in children) ...[
            _ChildChip(
              child: child,
              selected: child.id == selectedId,
              onTap: () => onSelect(child.id),
            ),
            Gap.xs,
          ],
        ],
      ),
    );
  }
}

class _ChildChip extends StatelessWidget {
  const _ChildChip({
    required this.child,
    required this.selected,
    required this.onTap,
  });

  final Student child;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.primaryTint : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? AppSizes.selectedBorderWidth : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChildAvatar(
                  studentId: child.id,
                  name: child.name,
                  gender: child.gender,
                  size: 32,
                ),
                Gap.xs,
                Text(
                  child.name,
                  style: AppText.labelSmall.copyWith(
                    fontSize: 15,
                    color: selected ? AppColors.primary : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.child,
    required this.summary,
    required this.onTap,
  });

  final Student child;
  final ChildTodaySummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Overline(ParentDashboardStrings.childToday(child.name)),
                    const SizedBox(height: 4),
                    Text(
                      ParentDashboardStrings.duration(summary.studiedMinutes),
                      style: AppText.display.copyWith(fontSize: 26),
                    ),
                    Text(
                      ParentDashboardStrings.ofGoal(
                        summary.goalMinutes,
                        studyingNow: summary.studyingNow,
                      ),
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: summary.goalProgress,
                size: 66,
                strokeWidth: 7,
              ),
            ],
          ),
          Gap.md,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: MiniStat(
                    icon: Icons.play_arrow_rounded,
                    color: AppColors.primary,
                    value: '${summary.lessons}',
                    label: ParentDashboardStrings.lessons,
                  ),
                ),
                Gap.xs,
                Expanded(
                  child: MiniStat(
                    icon: Icons.checklist_rounded,
                    color: AppColors.success,
                    value: summary.quizScorePercent == null
                        ? '—'
                        : '${summary.quizScorePercent}%',
                    label: ParentDashboardStrings.quizScore,
                  ),
                ),
                if (summary.showHomework) ...[
                  Gap.xs,
                  Expanded(
                    child: MiniStat(
                      icon: Icons.checklist_rtl_rounded,
                      color: AppColors.warning,
                      value:
                          '${summary.homeworkDone} / ${summary.homeworkTotal}',
                      label: ParentDashboardStrings.homework,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
