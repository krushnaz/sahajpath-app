import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';
import 'package:sahajpath_app/features/progress/presentation/widgets/mastery_widgets.dart';
import 'package:sahajpath_app/features/progress/presentation/widgets/week_bar_chart.dart';

/// Progress tab: summary stats, monthly goal, this week's study time, mastery by subject,
/// strong and weak concepts, and recent tests. Each section has its own empty state.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadStateView<ProgressCubit, ProgressOverview>(
      skeleton: SkeletonLayout.dashboard,
      builder: (context, data) => _ProgressView(data: data),
    );
  }
}

class _ProgressView extends StatefulWidget {
  const _ProgressView({required this.data});

  final ProgressOverview data;

  @override
  State<_ProgressView> createState() => _ProgressViewState();
}

class _ProgressViewState extends State<_ProgressView> {
  static const _collapsedSubjects = 3;
  var _showAllSubjects = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final subjects = _showAllSubjects
        ? data.subjects
        : data.subjects.take(_collapsedSubjects).toList();
    return RefreshIndicator(
      onRefresh: context.read<ProgressCubit>().load,
      child: AppPage(
        topTint: AppColors.headerCream,
        topTintHeight: 150,
        // Pinned title bar; the rest scrolls (and pulls to refresh).
        header: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(ProgressStrings.title, style: AppText.display),
                ),
              ),
              InfoPill(
                label: ProgressStrings.streak(data.streakDays),
                emoji: '🔥',
                background: AppColors.sun,
                foreground: AppColors.ink,
              ),
            ],
          ),
        ),
        children: [
          if (data.isEmpty) ...[
            const MessageCard(
              key: ValueKey('progress-empty'),
              icon: Icons.insights_rounded,
              title: ProgressStrings.emptyTitle,
              body: ProgressStrings.emptyBody,
            ),
            Gap.lg,
          ],
          _StatsGrid(data: data),
          Gap.md,
          if (data.goalHours > 0) ...[_GoalCard(data: data), Gap.md],
          _WeekCard(data: data),
          Gap.xl,
          SectionHeader(
            title: ProgressStrings.bySubject,
            actionLabel: data.subjects.length > _collapsedSubjects
                ? (_showAllSubjects
                      ? ProgressStrings.less
                      : ProgressStrings.all)
                : null,
            onAction: () =>
                setState(() => _showAllSubjects = !_showAllSubjects),
          ),
          Gap.sm,
          if (subjects.isEmpty)
            const _EmptyNote(text: ProgressStrings.noSubjects)
          else
            for (final subject in subjects) ...[
              _SubjectCard(subject: subject),
              Gap.sm,
            ],
          Gap.lg,
          const SectionHeader(title: ProgressStrings.concepts),
          Gap.sm,
          _ConceptsCard(
            title: ProgressStrings.strongConcepts,
            icon: Icons.emoji_events_rounded,
            color: AppColors.success,
            tint: AppColors.successTint,
            concepts: data.strongConcepts,
            emptyText: ProgressStrings.noStrongConcepts,
          ),
          Gap.sm,
          _ConceptsCard(
            title: ProgressStrings.weakConcepts,
            icon: Icons.fitness_center_rounded,
            color: AppColors.danger,
            tint: AppColors.dangerTint,
            concepts: data.weakConcepts,
            emptyText: ProgressStrings.noWeakConcepts,
          ),
          Gap.xl,
          SectionHeader(
            title: ProgressStrings.recentTests,
            actionLabel: data.recentTests.isEmpty
                ? null
                : ProgressStrings.practise,
            onAction: () => context.go(Routes.practice),
          ),
          Gap.sm,
          if (data.recentTests.isEmpty)
            const _EmptyNote(text: ProgressStrings.noTests)
          else
            for (final test in data.recentTests) ...[
              _TestCard(test: test),
              Gap.sm,
            ],
        ],
      ),
    );
  }
}

/// 2 × 2 summary: streak, total time, this week, average score.
class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.data});

  final ProgressOverview data;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCard(
        icon: Icons.local_fire_department_rounded,
        color: AppColors.warning,
        tint: AppColors.warningTint,
        value: '${data.streakDays}',
        label: ProgressStrings.dayStreak,
      ),
      _StatCard(
        icon: Icons.timer_outlined,
        color: AppColors.primary,
        tint: AppColors.primaryTint,
        value: ProgressStrings.hoursMinutes(
          Duration(minutes: data.totalMinutes),
        ),
        label: ProgressStrings.totalTime,
      ),
      _StatCard(
        icon: Icons.calendar_today_rounded,
        color: AppColors.primaryBright,
        tint: AppColors.primarySoft,
        value: ProgressStrings.hoursMinutes(data.weekTotal),
        label: ProgressStrings.thisWeek,
      ),
      _StatCard(
        icon: Icons.grade_rounded,
        color: AppColors.success,
        tint: AppColors.successTint,
        value: data.averageScore == null
            ? ProgressStrings.noValue
            : ProgressStrings.percentValue(data.averageScore!),
        label: ProgressStrings.averageScore,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.tint,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            IconTile(icon: icon, color: color, background: tint, size: 40),
            Gap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: AppText.title.copyWith(fontSize: 18),
                      maxLines: 1,
                    ),
                  ),
                  Text(
                    label,
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.data});

  final ProgressOverview data;

  @override
  Widget build(BuildContext context) {
    final pace = ProgressStrings.hoursMinutes(
      Duration(minutes: data.dailyPaceMinutes),
    );
    final statusColor = data.onTrack
        ? AppColors.success
        : AppColors.warningText;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Overline(
            ProgressStrings.goal(data.goalMonth),
            color: AppColors.warningText,
          ),
          Gap.xs,
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${data.doneHours}',
                style: AppText.display.copyWith(fontSize: 34),
              ),
              Gap.xs,
              Text(
                ProgressStrings.ofHours(data.goalHours),
                style: AppText.body,
              ),
            ],
          ),
          Gap.sm,
          AppProgressBar(
            value: data.goalFraction,
            height: 8,
            color: AppColors.sun,
          ),
          Gap.sm,
          Row(
            children: [
              IconTile(
                icon: data.onTrack
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
                color: statusColor,
                size: 18,
              ),
              Gap.xs,
              Expanded(
                child: Text(
                  data.onTrack
                      ? ProgressStrings.onTrack(pace)
                      : ProgressStrings.behind(pace),
                  style: AppText.caption.copyWith(
                    color: statusColor,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.data});

  final ProgressOverview data;

  @override
  Widget build(BuildContext context) {
    final studiedDays = data.week.where((d) => d.minutes > 0).length;
    final average = studiedDays == 0
        ? 0
        : data.week.fold<int>(0, (sum, d) => sum + d.minutes) ~/ studiedDays;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ProgressStrings.thisWeek,
                  style: AppText.label.copyWith(fontSize: 17),
                ),
              ),
              Text(
                ProgressStrings.hoursMinutes(data.weekTotal),
                style: AppText.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            studiedDays == 0
                ? ProgressStrings.noStudyThisWeek
                : ProgressStrings.dailyAverage(
                    ProgressStrings.hoursMinutes(Duration(minutes: average)),
                  ),
            style: AppText.caption,
          ),
          Gap.md,
          if (data.week.isEmpty)
            const _EmptyNote(text: ProgressStrings.noStudyThisWeek)
          else
            WeekBarChart(days: data.week, height: 110),
        ],
      ),
    );
  }
}

/// Per-subject mastery: ring, name, level badge and a mastery bar.
class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});

  final SubjectProgress subject;

  @override
  Widget build(BuildContext context) {
    // Below half way the ring turns sun-yellow, as in the design.
    final ringColor = subject.percent < 50 ? AppColors.sun : AppColors.primary;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      onTap: () => context.go(Routes.concepts(subject.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProgressRing(
                value: subject.percent / 100,
                size: 44,
                strokeWidth: 4.5,
                color: ringColor,
                labelStyle: AppText.caption.copyWith(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Gap.sm,
              Expanded(
                child: Text(
                  subject.name,
                  style: AppText.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (subject.level != null) MasteryBadge(subject.level!),
              Gap.xs,
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: AppColors.textSubtle,
              ),
            ],
          ),
          Gap.sm,
          AppProgressBar(
            value: subject.percent / 100,
            height: 6,
            color: subject.level == null
                ? ringColor
                : masteryColor(subject.level!),
          ),
        ],
      ),
    );
  }
}

class _ConceptsCard extends StatelessWidget {
  const _ConceptsCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.tint,
    required this.concepts,
    required this.emptyText,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Color tint;
  final List<ConceptHighlight> concepts;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(icon: icon, color: color, background: tint, size: 32),
              Gap.sm,
              Expanded(child: Text(title, style: AppText.labelSmall)),
            ],
          ),
          Gap.sm,
          if (concepts.isEmpty)
            Text(emptyText, style: AppText.caption)
          else
            for (final c in concepts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.level == null ? color : masteryColor(c.level!),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Gap.sm,
                    Expanded(
                      child: Text(
                        c.name,
                        style: AppText.labelSmall.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Gap.xs,
                    Text(
                      c.percent == null
                          ? c.subject
                          : ProgressStrings.conceptMeta(c.subject, c.percent!),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({required this.test});

  final RecentTest test;

  @override
  Widget build(BuildContext context) {
    final score = test.scorePercent;
    final color = score >= 75
        ? AppColors.success
        : score >= 50
        ? AppColors.sun
        : AppColors.danger;
    final date =
        test.dateLabel ??
        (test.submittedAt == null
            ? null
            : ProgressStrings.shortDate(test.submittedAt!));
    final meta = [test.subject, ?date].join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(
        test.attemptId == null
            ? Routes.testResult(test.testId)
            : Routes.attemptResult(test.testId, test.attemptId!),
      ),
      child: Row(
        children: [
          ProgressRing(
            value: score / 100,
            size: 44,
            strokeWidth: 4.5,
            color: color,
            labelStyle: AppText.caption.copyWith(
              color: AppColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  test.title,
                  style: AppText.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(meta, style: AppText.caption),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: AppColors.textSubtle,
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceMuted,
      borderColor: null,
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.textSubtle),
          Gap.sm,
          Expanded(child: Text(text, style: AppText.bodySmall)),
        ],
      ),
    );
  }
}
