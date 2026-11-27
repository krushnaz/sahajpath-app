import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';

/// Seven rounded bars (Mon→Sun) scaled to the busiest day; today is drawn in sun yellow.
class WeekBarChart extends StatelessWidget {
  const WeekBarChart({super.key, required this.days, this.height = 80});

  final List<DayStudy> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final peak = days.fold<int>(1, (m, d) => math.max(m, d.minutes));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              label:
                  '${ProgressStrings.dayLabel(day)}: ${ProgressStrings.hoursMinutes(Duration(minutes: day.minutes))}',
              excludeSemantics: true,
              child: Column(
                children: [
                  SizedBox(
                    height: height,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 22,
                        height: math.max(8, height * day.minutes / peak),
                        decoration: BoxDecoration(
                          color: day.isToday
                              ? AppColors.sun
                              : AppColors.primaryBright,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ProgressStrings.dayLabel(day),
                    style: AppText.caption.copyWith(
                      color: day.isToday
                          ? AppColors.warningText
                          : AppColors.textSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
