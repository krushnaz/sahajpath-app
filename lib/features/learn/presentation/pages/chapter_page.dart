import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/learn_strings.dart';
import 'package:sahajpath_app/features/learn/presentation/widgets/learn_widgets.dart';

/// Chapter detail: lessons with progress, chapter practice and "Resume lesson N".
class ChapterPage extends StatelessWidget {
  const ChapterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LoadStateView<ChapterCubit, ChapterDetail>(
        skeleton: SkeletonLayout.detail,
        builder: (context, chapter) => _ChapterView(chapter: chapter),
      ),
    );
  }
}

class _ChapterView extends StatelessWidget {
  const _ChapterView({required this.chapter});

  final ChapterDetail chapter;

  String _subtitle(LessonSummary lesson) => switch (lesson.status) {
    ProgressStatus.done =>
      lesson.doubtsAsked > 0
          ? LearnStrings.watchedDoubts(lesson.doubtsAsked)
          : LearnStrings.watched,
    ProgressStatus.inProgress => LearnStrings.resumeAt(lesson.resumeAt ?? ''),
    ProgressStatus.notStarted =>
      lesson.minutes == null
          ? LearnStrings.notStarted
          : LearnStrings.minutes(lesson.minutes!),
  };

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final resume = chapter.resumeIndex;
    final practice = chapter.practice;
    return Column(
      children: [
        Expanded(
          // The back / bookmark buttons float above the scrolling content (pinned).
          child: Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: topInset + 196,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              AppAssets.lessonReflection,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              excludeFromSemantics: true,
                            ),
                          ],
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -AppRadius.sheet),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(AppRadius.sheet),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.page,
                            AppSpacing.xl,
                            AppSpacing.page,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Overline(
                                LearnStrings.chapterOverline(
                                  chapter.subjectName,
                                  chapter.number,
                                ),
                              ),
                              Gap.xs,
                              Semantics(
                                header: true,
                                child: Text(
                                  chapter.title,
                                  style: AppText.display.copyWith(fontSize: 28),
                                ),
                              ),
                              Gap.xs,
                              Row(
                                children: [
                                  Text(
                                    LearnStrings.lessonsMinutes(
                                      chapter.lessons.length,
                                      chapter.minutes,
                                    ),
                                    style: AppText.caption,
                                  ),
                                  Gap.sm,
                                  Expanded(
                                    child: AppProgressBar(
                                      value: chapter.progress,
                                      height: 4,
                                    ),
                                  ),
                                  Gap.sm,
                                  Text(
                                    LearnStrings.percent(chapter.progress),
                                    style: AppText.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Gap.md,
                              if (chapter.lessons.isEmpty) ...[
                                Text(
                                  LearnStrings.noLessonVideos,
                                  style: AppText.body,
                                ),
                                Gap.md,
                              ],
                              for (final lesson in chapter.lessons) ...[
                                LessonTile(
                                  lesson: lesson,
                                  subtitle: _subtitle(lesson),
                                  onTap: () =>
                                      context.push(Routes.lesson(lesson.id)),
                                ),
                                Gap.xs,
                              ],
                              if (practice != null)
                                Callout(
                                  onTap: practice.locked
                                      ? () => _snack(
                                          context,
                                          LearnStrings.practiceLocked(
                                            practice.unlocksAfterLesson,
                                          ),
                                        )
                                      : () => context.push(
                                          Routes.testIntro(practice.testId),
                                        ),
                                  child: Row(
                                    children: [
                                      const IconTile(
                                        icon: Icons.checklist_rounded,
                                        color: AppColors.warning,
                                        background: AppColors.surface,
                                        size: 44,
                                      ),
                                      Gap.sm,
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              LearnStrings.chapterPractice,
                                              style: AppText.labelSmall,
                                            ),
                                            Text(
                                              LearnStrings.practiceMeta(
                                                practice.questionCount,
                                                practice.unlocksAfterLesson,
                                              ),
                                              style: AppText.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        practice.locked
                                            ? Icons.lock_outline_rounded
                                            : Icons.arrow_forward_rounded,
                                        color: AppColors.textSubtle,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.page,
                right: AppSpacing.page,
                top: topInset + AppSpacing.xs,
                child: Row(
                  children: [
                    const AppBackButton(),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.bookmark_border_rounded,
                      tooltip: LearnStrings.bookmark,
                      onPressed: () =>
                          _snack(context, LearnStrings.bookmarkSoon),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              0,
            ),
            child: resume == null
                ? PrimaryButton(
                    label: LearnStrings.chapterDone,
                    onPressed: practice == null
                        ? null
                        : () => context.push(Routes.testIntro(practice.testId)),
                  )
                : PrimaryButton(
                    label: LearnStrings.resumeLesson(resume + 1),
                    trailingArrow: false,
                    leading: const Icon(Icons.play_lesson_rounded, size: 20),
                    onPressed: () =>
                        context.push(Routes.lesson(chapter.lessons[resume].id)),
                  ),
          ),
        ),
      ],
    );
  }
}
