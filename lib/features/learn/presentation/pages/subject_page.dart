import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/learn_strings.dart';
import 'package:sahajpath_app/features/learn/presentation/widgets/learn_widgets.dart';

/// Subject chapter list ("Science · 3 done · 1 in progress · 8 to go").
class SubjectPage extends StatelessWidget {
  const SubjectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LoadStateView<SubjectCubit, SubjectChapters>(
        skeleton: SkeletonLayout.list,
        builder: (context, data) => _SubjectView(data: data),
      ),
    );
  }
}

class _SubjectView extends StatelessWidget {
  const _SubjectView({required this.data});

  final SubjectChapters data;

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(data.subject.kind);
    return ColoredBox(
      color: style.tint,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: data.subject.name,
              subtitle: LearnStrings.subjectMeta(
                data.grade,
                data.board,
                data.chapters.length,
              ),
              trailing: CircleIconButton(
                icon: Icons.search_rounded,
                tooltip: LearnStrings.search,
                onPressed: () => context.push(Routes.learnSearch),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Wrap(
                spacing: AppSpacing.xs,
                children: [
                  InfoPill(
                    label: LearnStrings.doneCount(
                      data.count(ProgressStatus.done),
                    ),
                    background: AppColors.success,
                    foreground: Colors.white,
                  ),
                  InfoPill(
                    label: LearnStrings.inProgressCount(
                      data.count(ProgressStatus.inProgress),
                    ),
                    background: AppColors.primaryTint,
                    foreground: AppColors.primary,
                  ),
                  InfoPill(
                    label: LearnStrings.toGoCount(
                      data.count(ProgressStatus.notStarted),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppRadius.sheet),
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  children: [
                    const SectionLabel(LearnStrings.chapters),
                    Gap.sm,
                    if (data.chapters.isEmpty)
                      MessageCard(
                        icon: Icons.video_library_outlined,
                        title: LearnStrings.noChaptersTitle,
                        body: LearnStrings.noChaptersBody(data.subject.name),
                        action: SecondaryButton(
                          label: LearnStrings.refresh,
                          expand: false,
                          height: 46,
                          leading: const Icon(Icons.refresh_rounded, size: 20),
                          onPressed: () => context.read<SubjectCubit>().load(),
                        ),
                      ),
                    for (final chapter in data.chapters) ...[
                      _ChapterRow(subjectId: data.subject.id, chapter: chapter),
                      Gap.xs,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.subjectId, required this.chapter});

  final String subjectId;
  final ChapterSummary chapter;

  @override
  Widget build(BuildContext context) {
    final (numberBg, numberFg) = switch (chapter.status) {
      ProgressStatus.done => (AppColors.successTint, AppColors.success),
      ProgressStatus.inProgress => (AppColors.primaryTint, AppColors.primary),
      ProgressStatus.notStarted => (AppColors.surfaceMuted, AppColors.inkSoft),
    };
    final current = chapter.status == ProgressStatus.inProgress;
    return AppCard(
      borderColor: current ? AppColors.primary : AppColors.border,
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: () => context.push(Routes.chapter(subjectId, chapter.id)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: numberBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              chapter.number.toString().padLeft(2, '0'),
              style: AppText.labelSmall.copyWith(
                color: numberFg,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(chapter.title, style: AppText.labelSmall),
                Gap.xxs,
                Text(
                  LearnStrings.lessonsMinutes(
                    chapter.lessonCount,
                    chapter.minutes,
                  ),
                  style: AppText.caption,
                ),
                if (current) ...[
                  Gap.xs,
                  AppProgressBar(value: chapter.progress, height: 4),
                ],
              ],
            ),
          ),
          Gap.sm,
          switch (chapter.status) {
            ProgressStatus.done => const DoneCheck(),
            ProgressStatus.inProgress => Text(
              LearnStrings.percent(chapter.progress),
              style: AppText.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            ProgressStatus.notStarted => const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.textSubtle,
            ),
          },
        ],
      ),
    );
  }
}
