import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/learn_strings.dart';

/// Colour family and icon for a subject card.
class SubjectStyle {
  const SubjectStyle(this.color, this.tint, this.icon);

  final Color color;
  final Color tint;
  final IconData icon;

  static SubjectStyle of(SubjectKind kind) => switch (kind) {
    SubjectKind.maths => const SubjectStyle(
      AppColors.primary,
      AppColors.primaryTint,
      Icons.bar_chart_rounded,
    ),
    SubjectKind.science => const SubjectStyle(
      AppColors.success,
      AppColors.successTint,
      Icons.emoji_objects_rounded,
    ),
    SubjectKind.english => const SubjectStyle(
      AppColors.sun,
      AppColors.warningTint,
      Icons.assignment_rounded,
    ),
    SubjectKind.hindi => const SubjectStyle(
      AppColors.primary,
      AppColors.primaryTint,
      Icons.translate_rounded,
    ),
    SubjectKind.socialScience => const SubjectStyle(
      AppColors.success,
      AppColors.successTint,
      Icons.public_rounded,
    ),
    SubjectKind.computer => const SubjectStyle(
      AppColors.sun,
      AppColors.warningTint,
      Icons.computer_rounded,
    ),
    SubjectKind.other => const SubjectStyle(
      AppColors.primary,
      AppColors.primaryTint,
      Icons.menu_book_rounded,
    ),
  };

  /// Icon colour: the yellow family uses orange for contrast on white.
  Color get iconColor => color == AppColors.sun ? AppColors.warning : color;
}

/// Lesson row: thumbnail (with watched progress), title, status line and trailing state.
/// The in-progress lesson is highlighted (blue outline + tint).
class LessonTile extends StatelessWidget {
  const LessonTile({
    super.key,
    required this.lesson,
    required this.subtitle,
    required this.onTap,
    this.subtitleColor,
  });

  final LessonSummary lesson;
  final String subtitle;
  final Color? subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final current = lesson.status == ProgressStatus.inProgress;
    return AppCard(
      selected: current,
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: Row(
        children: [
          Stack(
            children: [
              VideoThumbnail(
                image: AppAssets.lessonReflection,
                imageUrl: lesson.thumbnailUrl,
                duration: lesson.duration,
              ),
              if (current && lesson.watchedFraction > 0)
                Positioned(
                  left: 0,
                  bottom: 0,
                  width: 96 * lesson.watchedFraction,
                  height: 3,
                  child: const ColoredBox(color: AppColors.primary),
                ),
            ],
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.title,
                  style: AppText.labelSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Gap.xxs,
                Text(
                  subtitle,
                  style: AppText.caption.copyWith(
                    color:
                        subtitleColor ??
                        (current ? AppColors.primary : AppColors.textSubtle),
                  ),
                ),
              ],
            ),
          ),
          Gap.xs,
          LessonStateIcon(status: lesson.status),
        ],
      ),
    );
  }
}

class LessonStateIcon extends StatelessWidget {
  const LessonStateIcon({super.key, required this.status});

  final ProgressStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    ProgressStatus.done => const DoneCheck(),
    ProgressStatus.inProgress => const Icon(
      Icons.play_circle_fill_rounded,
      color: AppColors.primary,
      size: 24,
    ),
    ProgressStatus.notStarted => const Icon(
      Icons.play_circle_outline_rounded,
      color: AppColors.textSubtle,
      size: 24,
    ),
  };
}

/// Filled green circle with a white tick.
class DoneCheck extends StatelessWidget {
  const DoneCheck({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.success,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.check_rounded, size: size * 0.68, color: Colors.white),
    );
  }
}

StatusKind conceptStatusKind(ConceptLevel level) => switch (level) {
  ConceptLevel.mastered => StatusKind.mastered,
  ConceptLevel.improving => StatusKind.improving,
  ConceptLevel.practising => StatusKind.practising,
  ConceptLevel.needsSupport => StatusKind.needsSupport,
  ConceptLevel.notStarted => StatusKind.notStarted,
};

String conceptLabel(ConceptLevel level) => switch (level) {
  ConceptLevel.mastered => LearnStrings.mastered,
  ConceptLevel.improving => LearnStrings.improving,
  ConceptLevel.practising => LearnStrings.practising,
  ConceptLevel.needsSupport => LearnStrings.needsSupport,
  ConceptLevel.notStarted => LearnStrings.notStarted,
};

/// Grey caps section label ("CHAPTERS", "LESSONS", "DOWNLOADED · 3").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Overline(text, color: AppColors.textSubtle);
}
