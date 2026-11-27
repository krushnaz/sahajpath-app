import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/widgets/parent_widgets.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/widgets/week_bar_chart.dart';

/// Parent Home sections under the "today" card (PAR-01): key numbers, alerts, the week,
/// subjects, recent activity and tests, and strong / weak areas. Every section has an empty
/// state so a new child's dashboard still reads well.
class DashboardSections extends StatelessWidget {
  const DashboardSections({
    super.key,
    required this.childName,
    required this.summary,
    required this.today,
    this.onAlertTap,
  });

  final String childName;
  final ChildTodaySummary summary;
  final DateTime today;
  final VoidCallback? onAlertTap;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Gap.md,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: MiniStat(
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.warning,
                  value: ParentDashboardStrings.days(s.streakDays),
                  label: ParentDashboardStrings.streak,
                ),
              ),
              Gap.xs,
              Expanded(
                child: MiniStat(
                  icon: Icons.insights_rounded,
                  color: AppColors.success,
                  value: s.averageScore == null
                      ? ParentDashboardStrings.noScore
                      : ParentDashboardStrings.percentValue(s.averageScore!),
                  label: ParentDashboardStrings.avgScore,
                ),
              ),
              Gap.xs,
              Expanded(
                child: MiniStat(
                  icon: Icons.schedule_rounded,
                  color: AppColors.primary,
                  value: ParentDashboardStrings.lastActiveLabel(
                    s.lastActiveAt,
                    today,
                  ),
                  label: ParentDashboardStrings.lastActive,
                ),
              ),
            ],
          ),
        ),
        if (s.alerts.isNotEmpty) ...[
          Gap.lg,
          const SectionHeader(title: ParentDashboardStrings.alertsSection),
          Gap.sm,
          for (final alert in s.alerts) ...[
            Callout(
              color: alert.warning
                  ? AppColors.dangerTint
                  : AppColors.warningTint,
              onTap: onAlertTap,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ToneIcon(
                    icon: alert.warning
                        ? Icons.warning_rounded
                        : Icons.info_rounded,
                    color: alert.warning
                        ? AppColors.danger
                        : AppColors.warningText,
                    background: Colors.white,
                    size: 40,
                  ),
                  Gap.sm,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ParentDashboardStrings.alertTitle(alert, childName),
                          style: AppText.labelSmall.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ParentDashboardStrings.alertBody(alert, childName),
                          style: AppText.caption.copyWith(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Gap.xs,
          ],
        ],
        Gap.lg,
        _WeekCard(summary: s, today: today),
        Gap.lg,
        const SectionHeader(title: ParentDashboardStrings.subjects),
        Gap.sm,
        if (s.subjects.isEmpty)
          const _EmptyNote(ParentDashboardStrings.noSubjects)
        else
          AppCard(
            child: Column(
              children: [
                for (final (i, subject) in s.subjects.indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.lg),
                  _SubjectRow(subject: subject),
                ],
              ],
            ),
          ),
        Gap.lg,
        const SectionHeader(title: ParentDashboardStrings.strongAreas),
        Gap.sm,
        _AreasCard(strong: s.strongAreas, weak: s.weakAreas),
        Gap.lg,
        const SectionHeader(title: ParentDashboardStrings.recentActivity),
        Gap.sm,
        if (s.recentActivity.isEmpty)
          const _EmptyNote(ParentDashboardStrings.noActivity)
        else
          AppCard(
            child: Column(
              children: [
                for (final (i, a) in s.recentActivity.take(6).indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.md),
                  _ActivityRow(activity: a),
                ],
              ],
            ),
          ),
        Gap.lg,
        const SectionHeader(title: ParentDashboardStrings.recentTests),
        Gap.sm,
        if (s.recentAttempts.isEmpty)
          const _EmptyNote(ParentDashboardStrings.noTests)
        else
          AppCard(
            child: Column(
              children: [
                for (final (i, t) in s.recentAttempts.take(5).indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.md),
                  _AttemptRow(attempt: t),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.surfaceMuted,
    borderColor: null,
    child: Text(text, style: AppText.bodySmall),
  );
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.summary, required this.today});

  final ChildTodaySummary summary;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    bool isToday(DateTime d) =>
        d.year == today.year && d.month == today.month && d.day == today.day;
    final days = [
      for (final d in summary.weekly)
        DayStudy(
          label: ParentDashboardStrings.weekdayLetter(d.date),
          minutes: d.minutes,
          isToday: isToday(d.date),
        ),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ParentDashboardStrings.weeklyStudy,
                  style: AppText.labelSmall.copyWith(fontSize: 15),
                ),
              ),
              Text(
                ParentDashboardStrings.weekTotal(summary.weekMinutes),
                style: AppText.label.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          Text(
            '${ParentDashboardStrings.duration(summary.totalMinutes)} '
            '${ParentDashboardStrings.totalTime}',
            style: AppText.caption,
          ),
          Gap.md,
          if (days.isEmpty || summary.weekMinutes == 0)
            Text(
              ParentDashboardStrings.noStudyThisWeek,
              style: AppText.bodySmall,
            )
          else
            WeekBarChart(days: days, height: 72),
        ],
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.subject});

  final ChildSubjectProgress subject;

  @override
  Widget build(BuildContext context) {
    final mastery = subject.masteryPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                subject.name,
                style: AppText.labelSmall.copyWith(fontSize: 15),
              ),
            ),
            Text(
              mastery == null
                  ? ParentDashboardStrings.notTestedYet
                  : ParentDashboardStrings.percentValue(mastery),
              style: AppText.labelSmall.copyWith(
                color: mastery == null
                    ? AppColors.textMuted
                    : mastery >= 60
                    ? AppColors.success
                    : AppColors.warningText,
              ),
            ),
          ],
        ),
        Gap.xs,
        AppProgressBar(
          value: subject.totalChapters == 0
              ? 0
              : subject.completedChapters / subject.totalChapters,
        ),
        Gap.xxs,
        Text(
          '${ParentDashboardStrings.chapters(subject.completedChapters, subject.totalChapters)}'
          ' · ${ParentDashboardStrings.subjectMinutes(subject.minutes)}',
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _AreasCard extends StatelessWidget {
  const _AreasCard({required this.strong, required this.weak});

  final List<ConceptArea> strong;
  final List<ConceptArea> weak;

  @override
  Widget build(BuildContext context) {
    if (strong.isEmpty && weak.isEmpty) {
      return const _EmptyNote(ParentDashboardStrings.noAreas);
    }
    Widget chips(List<ConceptArea> items, Color fg, Color bg) => Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final a in items)
          InfoPill(
            label: '${a.topic} · ${a.percent}%',
            background: bg,
            foreground: fg,
          ),
      ],
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (strong.isNotEmpty) ...[
            const Overline(
              ParentDashboardStrings.strongAreas,
              color: AppColors.success,
            ),
            Gap.xs,
            chips(strong, AppColors.success, AppColors.successTint),
          ],
          if (weak.isNotEmpty) ...[
            if (strong.isNotEmpty) Gap.md,
            const Overline(
              ParentDashboardStrings.weakAreas,
              color: AppColors.warningText,
            ),
            Gap.xs,
            chips(weak, AppColors.warningText, AppColors.warningTint),
          ],
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity});

  final ChildActivity activity;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (activity.type) {
      ChildActivityType.lessonVideo => (
        Icons.play_circle_rounded,
        AppColors.primary,
      ),
      ChildActivityType.practice => (
        Icons.edit_note_rounded,
        AppColors.success,
      ),
      ChildActivityType.tutor => (Icons.chat_rounded, AppColors.warning),
    };
    return Row(
      children: [
        Icon(icon, color: color, size: 24),
        Gap.sm,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ParentDashboardStrings.activityTitle(activity),
                style: AppText.labelSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                ParentDashboardStrings.activityDetail(activity),
                style: AppText.caption,
              ),
            ],
          ),
        ),
        Gap.xs,
        Text(
          ParentDashboardStrings.activityWhen(activity.at),
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({required this.attempt});

  final ChildAttempt attempt;

  @override
  Widget build(BuildContext context) {
    final p = attempt.percent;
    final (fg, bg) = p >= 60
        ? (AppColors.success, AppColors.successTint)
        : p >= 40
        ? (AppColors.warningText, AppColors.warningTint)
        : (AppColors.danger, AppColors.dangerTint);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                attempt.title,
                style: AppText.labelSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                [
                  ?attempt.subject,
                  if (attempt.submittedAt != null)
                    ParentDashboardStrings.activityWhen(attempt.submittedAt!),
                ].join(' · '),
                style: AppText.caption,
              ),
            ],
          ),
        ),
        InfoPill(
          label: ParentDashboardStrings.percentValue(p),
          background: bg,
          foreground: fg,
        ),
      ],
    );
  }
}
