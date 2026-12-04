import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';

/// Weekly study-time bars. Days that met the goal are green, missed days are a short grey
/// stub (red day label), others blue. A dashed orange line marks the daily goal.
class StudyTimeChart extends StatelessWidget {
  const StudyTimeChart({
    super.key,
    required this.days,
    required this.goalMinutes,
    this.height = 96,
    this.showGoalLine = true,
    this.showLabels = true,
    this.barWidth = 22,
  });

  final List<DayStudy> days;
  final int goalMinutes;
  final double height;
  final bool showGoalLine;
  final bool showLabels;
  final double barWidth;

  @override
  Widget build(BuildContext context) {
    final scale = math.max(
      goalMinutes,
      days.fold<int>(0, (m, d) => math.max(m, d.minutes)),
    );
    final summary = days
        .map(
          (d) =>
              '${ParentReportsStrings.weekdayShort(d.date)} '
              '${ParentReportsStrings.duration(d.minutes)}',
        )
        .join(', ');
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final day in days)
                      Container(
                        width: day.missed ? barWidth * 0.8 : barWidth,
                        height: day.missed
                            ? 3
                            : math.max(6, height * day.minutes / scale),
                        decoration: BoxDecoration(
                          color: _barColor(day),
                          borderRadius: BorderRadius.circular(
                            day.missed ? 2 : 6,
                          ),
                        ),
                      ),
                  ],
                ),
                if (showGoalLine && goalMinutes > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: height * (1 - goalMinutes / scale),
                    child: const _DashedLine(color: AppColors.sun),
                  ),
              ],
            ),
          ),
          if (showLabels) ...[
            Gap.xs,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final day in days)
                  SizedBox(
                    width: barWidth,
                    child: Text(
                      ParentReportsStrings.weekdayInitial(day.date),
                      textAlign: TextAlign.center,
                      style: AppText.caption.copyWith(
                        color: day.missed
                            ? AppColors.danger
                            : AppColors.textSubtle,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _barColor(DayStudy day) {
    if (day.missed) {
      return showGoalLine ? AppColors.borderStrong : AppColors.primary;
    }
    return day.minutes >= goalMinutes ? AppColors.success : AppColors.primary;
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(color)),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 4, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Small coloured dot + label used in the chart legend.
class LegendDot extends StatelessWidget {
  const LegendDot({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption),
      ],
    );
  }
}

/// Maps a concept status to the shared [StatusBadge].
class ConceptStatusBadge extends StatelessWidget {
  const ConceptStatusBadge({super.key, required this.status});

  final ConceptStatus status;

  @override
  Widget build(BuildContext context) {
    final kind = switch (status) {
      ConceptStatus.needsSupport => StatusKind.needsSupport,
      ConceptStatus.practising => StatusKind.practising,
      ConceptStatus.improving => StatusKind.improving,
      ConceptStatus.mastered => StatusKind.mastered,
    };
    return StatusBadge(
      kind: kind,
      label: ParentReportsStrings.status(status),
      filled: status == ConceptStatus.mastered,
    );
  }
}

/// Icon + label button with a hairline border ("PDF", "Share"); compact height.
class CompactOutlinedButton extends StatelessWidget {
  const CompactOutlinedButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.height = 40,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        side: const BorderSide(color: AppColors.border, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: AppText.labelSmall.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Compact filled button with optional leading icon ("Open report", "Download PDF").
class CompactFilledButton extends StatelessWidget {
  const CompactFilledButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 40,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: Size(0, height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      textStyle: AppText.labelSmall.copyWith(fontWeight: FontWeight.w700),
    );
    return icon == null
        ? FilledButton(onPressed: onPressed, style: style, child: Text(label))
        : FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 20),
            label: Text(label),
          );
  }
}

/// Snackbar for actions that need the report service (share / download).
void showServerPendingMessage(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text(ParentReportsStrings.serverPending)),
    );
}

/// Homework counts of a stored report.
class ReportHomeworkCard extends StatelessWidget {
  const ReportHomeworkCard({super.key, required this.homework});

  final HomeworkCounts homework;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, int value, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.bodySmall.copyWith(color: AppColors.ink),
            ),
          ),
          Text(
            '$value',
            style: AppText.labelSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ParentReportsStrings.homework,
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
          row(ParentReportsStrings.homeworkCompleted, homework.completed),
          row(ParentReportsStrings.homeworkOpen, homework.open),
          row(
            ParentReportsStrings.homeworkOverdue,
            homework.overdue,
            color: homework.overdue > 0 ? AppColors.danger : null,
          ),
        ],
      ),
    );
  }
}

/// Topic names that need support (stored report `weakTopics`).
class ReportTopicsCard extends StatelessWidget {
  const ReportTopicsCard({super.key, required this.topics});

  final List<String> topics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ParentReportsStrings.needsSupportTopics,
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
          for (final topic in topics) ...[
            Gap.xs,
            Row(
              children: [
                Expanded(
                  child: Text(
                    topic,
                    style: AppText.bodySmall.copyWith(color: AppColors.ink),
                  ),
                ),
                const ConceptStatusBadge(status: ConceptStatus.needsSupport),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The parent tip of a stored report.
class ReportTipCallout extends StatelessWidget {
  const ReportTipCallout(this.tip, {super.key});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Callout(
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
                  ParentReportsStrings.tip,
                  style: AppText.labelSmall.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  tip,
                  style: AppText.bodySmall.copyWith(color: AppColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
