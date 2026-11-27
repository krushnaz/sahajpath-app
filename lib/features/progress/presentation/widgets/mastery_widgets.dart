import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';

/// Colour of each mastery level in bars, legends and rings.
Color masteryColor(MasteryLevel level) => switch (level) {
  MasteryLevel.mastered => AppColors.success,
  MasteryLevel.improving => AppColors.success.withValues(alpha: 0.3),
  MasteryLevel.practising => AppColors.sun,
  MasteryLevel.learning => AppColors.primary,
  MasteryLevel.needsSupport => AppColors.danger,
  MasteryLevel.notStarted => AppColors.borderStrong,
};

StatusKind _statusKind(MasteryLevel level) => switch (level) {
  MasteryLevel.mastered => StatusKind.mastered,
  MasteryLevel.improving => StatusKind.improving,
  MasteryLevel.practising => StatusKind.practising,
  MasteryLevel.learning => StatusKind.learning,
  MasteryLevel.needsSupport => StatusKind.needsSupport,
  MasteryLevel.notStarted => StatusKind.notStarted,
};

/// "⚠ Needs Support", "✎ Practising", solid green "Mastered".
class MasteryBadge extends StatelessWidget {
  const MasteryBadge(this.level, {super.key});

  final MasteryLevel level;

  @override
  Widget build(BuildContext context) => StatusBadge(
    kind: _statusKind(level),
    label: ProgressStrings.level(level),
    filled: level == MasteryLevel.mastered,
  );
}
