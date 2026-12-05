import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/tutor_intro_strings.dart';

/// "A quick warm-up, not a test": the subjects the starting check covers.
class WarmupIntroPage extends StatelessWidget {
  const WarmupIntroPage({super.key});

  /// Back or skip: to the previous screen, or home when the warm-up was opened directly
  /// (after child setup there is nothing behind it). The starting check stays optional.
  static void leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return PopScope(
      // System back: same as the back button (never closes the app from here).
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: LoadStateView<WarmupIntroCubit, List<WarmupSubject>>(
        skeleton: SkeletonLayout.detail,
        builder: (context, subjects) {
          final minutes = subjects.fold<int>(0, (sum, s) => sum + s.minutes);
          return IllustratedScaffold(
            illustration: AppAssets.warmupRocket,
            headerColor: AppColors.headerCream,
            headerHeight: height * 0.3,
            illustrationFit: BoxFit.cover,
            illustrationAlignment: const Alignment(0.4, 0.5),
            leading: AppBackButton(onPressed: () => leave(context)),
            tags: const [
              PositionedTag(
                left: AppSpacing.page,
                top: 64,
                child: FloatingTag(
                  label: TutorIntroStrings.noPressure,
                  angle: 0.05,
                  leading: Text('😊', style: TextStyle(fontSize: 14)),
                ),
              ),
            ],
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AccentHeadline([
                  TutorIntroStrings.warmupTitleA,
                  TutorIntroStrings.warmupTitleB,
                ]),
                Gap.xs,
                Text(TutorIntroStrings.warmupBody, style: AppText.body),
                Gap.md,
                for (var i = 0; i < subjects.length; i++) ...[
                  if (i > 0) Gap.xs,
                  _SubjectRow(subject: subjects[i], upNext: i == 0),
                ],
              ],
            ),
            bottom: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrimaryButton(
                  label: TutorIntroStrings.startWarmup,
                  onPressed: () => context.push(Routes.warmupQuiz),
                ),
                Gap.xs,
                Text(
                  TutorIntroStrings.aboutMinutes(minutes),
                  style: AppText.caption,
                ),
                LinkButton(
                  label: TutorIntroStrings.skipForNow,
                  style: AppText.label,
                  onPressed: () => context.go(Routes.home),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.subject, required this.upNext});

  final WarmupSubject subject;
  final bool upNext;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          IconTile(
            icon: subjectIcon(subject.id),
            background: AppColors.primaryTint,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject.name, style: AppText.labelSmall),
                Text(
                  TutorIntroStrings.questionsMeta(
                    subject.questionCount,
                    subject.minutes,
                  ),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (upNext)
            const InfoPill(
              label: TutorIntroStrings.upNext,
              background: AppColors.primaryTint,
              foreground: AppColors.primary,
            )
          else
            InfoPill(label: TutorIntroStrings.qs(subject.questionCount)),
        ],
      ),
    );
  }
}

/// Outline icon per subject id (used by the warm-up screens).
IconData subjectIcon(String id) => switch (id) {
  'maths' => Icons.bar_chart_rounded,
  'science' => Icons.emoji_objects_outlined,
  'english' => Icons.assignment_outlined,
  'hindi' => Icons.translate_rounded,
  _ => Icons.menu_book_outlined,
};
