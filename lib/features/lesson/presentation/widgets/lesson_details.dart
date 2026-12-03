import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';

/// Lesson info under the player: overline, title, teacher, concept stage, tabs and the
/// transcript / notes / up-next content.
class LessonDetails extends StatelessWidget {
  const LessonDetails({
    super.key,
    required this.state,
    required this.onOpenLesson,
    this.bottomPadding = 96,
  });

  final LessonState state;
  final ValueChanged<String> onOpenLesson;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonCubit>();
    final lesson = state.lesson!;
    final nextCheck = lesson.quickChecks
        .where((c) => !state.completedChecks.contains(c.id))
        .firstOrNull;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        bottomPadding,
      ),
      children: [
        Overline(
          LessonStrings.overline(
            lesson.subjectName,
            lesson.chapterNumber,
            lesson.lessonNumber,
          ),
        ),
        Gap.xxs,
        Semantics(
          header: true,
          child: Text(lesson.title, style: AppText.titleLarge),
        ),
        Gap.xxs,
        Row(
          children: [
            Flexible(
              child: Text(
                LessonStrings.teacherLine(lesson.teacherName, lesson.duration),
                style: AppText.caption,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Gap.xs,
            StageBadge(stage: lesson.conceptStage),
          ],
        ),
        Gap.md,
        Row(
          children: [
            for (final (tab, label) in [
              (LessonTab.transcript, LessonStrings.transcript),
              (LessonTab.notes, LessonStrings.notes),
              (LessonTab.upNext, LessonStrings.upNext),
            ]) ...[
              SelectChip(
                label: label,
                selected: state.tab == tab,
                dense: true,
                onTap: () => cubit.setTab(tab),
              ),
              Gap.xs,
            ],
          ],
        ),
        Gap.sm,
        ...switch (state.tab) {
          LessonTab.transcript => [
            for (var i = 0; i < lesson.transcript.length; i++)
              _TranscriptRow(
                line: lesson.transcript[i],
                active: i == state.activeLine,
                onTap: () => cubit.seek(lesson.transcript[i].at),
              ),
            if (nextCheck != null) ...[
              Gap.xs,
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    size: 18,
                    color: AppColors.warning,
                  ),
                  Gap.xs,
                  Text(
                    LessonStrings.quickCheckComing(nextCheck.at),
                    style: AppText.caption.copyWith(color: AppColors.inkSoft),
                  ),
                ],
              ),
            ],
          ],
          LessonTab.notes => [
            if (lesson.notes.isEmpty)
              Text(LessonStrings.noNotes, style: AppText.bodySmall)
            else
              for (final note in lesson.notes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 7),
                        child: Icon(
                          Icons.circle,
                          size: 6,
                          color: AppColors.primary,
                        ),
                      ),
                      Gap.sm,
                      Expanded(
                        child: Text(
                          note,
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          LessonTab.upNext => [
            if (lesson.upNext.isEmpty)
              Text(LessonStrings.noUpNext, style: AppText.bodySmall)
            else
              for (final next in lesson.upNext)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.all(10),
                    onTap: () => onOpenLesson(next.id),
                    child: Row(
                      children: [
                        VideoThumbnail(
                          image: next.posterImage,
                          imageUrl: next.posterUrl,
                          duration: LessonStrings.countdown(next.duration),
                        ),
                        Gap.sm,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(next.title, style: AppText.labelSmall),
                              Text(
                                LessonStrings.upNextMeta(next.duration),
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.play_circle_outline_rounded,
                          color: AppColors.textSubtle,
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        },
      ],
    );
  }
}

class _TranscriptRow extends StatelessWidget {
  const _TranscriptRow({
    required this.line,
    required this.active,
    required this.onTap,
  });

  final TranscriptLine line;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? AppColors.primaryTint : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    LessonStrings.clock(line.at),
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: active ? AppColors.primary : AppColors.textSubtle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    line.text,
                    style: AppText.bodySmall.copyWith(
                      color: active ? AppColors.ink : AppColors.textMuted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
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

/// Concept-stage pill ("Learning", "Practising").
class StageBadge extends StatelessWidget {
  const StageBadge({super.key, required this.stage});

  final ConceptStage stage;

  @override
  Widget build(BuildContext context) {
    final kind = switch (stage) {
      ConceptStage.notStarted => StatusKind.notStarted,
      ConceptStage.learning => StatusKind.learning,
      ConceptStage.practising => StatusKind.practising,
      ConceptStage.improving => StatusKind.improving,
      ConceptStage.needsSupport => StatusKind.needsSupport,
      ConceptStage.mastered => StatusKind.mastered,
    };
    return StatusBadge(kind: kind, label: LessonStrings.stage(stage));
  }
}
