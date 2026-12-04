import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/discuss_with_tutor.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';
import 'package:sahajpath_app/features/progress/presentation/widgets/mastery_widgets.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Marks, time and the concepts to work on after a test.
class TestResultPage extends StatelessWidget {
  const TestResultPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<TestResultCubit, TestResult>(
          skeleton: SkeletonLayout.detail,
          builder: (context, result) => _ResultView(result: result),
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.result});

  final TestResult result;

  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.practice);

  @override
  Widget build(BuildContext context) {
    final name = context.select((ActiveStudentCubit c) => c.state?.name) ?? '';
    final minutes = result.timeTaken.inMinutes;
    final seconds = result.timeTaken.inSeconds.remainder(60);
    final time = '$minutes:${seconds.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              CircleIconButton(
                icon: Icons.close_rounded,
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                size: 40,
                onPressed: () => _close(context),
              ),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(PracticeStrings.resultTitle, style: AppText.title),
                    Text(
                      PracticeStrings.finishedIn(result.title, time),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: AppSpacing.pagePadding,
            children: [
              _Banner(
                label: result.aiMarked
                    ? PracticeStrings.checkedByAiTutor
                    : result.autoChecked || result.correctCount != null
                    ? PracticeStrings.markedAutomatically
                    : PracticeStrings.checkedByTutor,
              ),
              Gap.md,
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${result.percent}%',
                      style: AppText.headline.copyWith(
                        color: result.percent >= 60
                            ? AppColors.success
                            : AppColors.warningText,
                        fontSize: 26,
                      ),
                    ),
                    TextSpan(
                      text: result.percent >= 60
                          ? PracticeStrings.shabash(name)
                          : PracticeStrings.keepGoing,
                      style: AppText.headline.copyWith(fontSize: 26),
                    ),
                  ],
                ),
              ),
              if (result.autoChecked || result.aiMarked) ...[
                Gap.sm,
                Callout(
                  color: AppColors.primaryTint,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      Gap.xs,
                      Expanded(
                        child: Text(
                          [
                            if (result.aiMarked) PracticeStrings.aiMarkedNote,
                            if (result.autoChecked)
                              PracticeStrings.autoCheckedNote,
                          ].join(' '),
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Gap.md,
              Row(
                children: [
                  if (result.correctCount != null &&
                      result.questionCount != null) ...[
                    Expanded(
                      child: _ScoreTile(
                        icon: Icons.task_alt_rounded,
                        color: AppColors.success,
                        value:
                            '${result.correctCount} / ${result.questionCount}',
                        label: PracticeStrings.correctLabel,
                      ),
                    ),
                    Gap.xs,
                  ],
                  Expanded(
                    child: _ScoreTile(
                      icon: Icons.check_circle_rounded,
                      color: AppColors.success,
                      value:
                          '${PracticeStrings.score(result.mcqScore)} / ${PracticeStrings.score(result.mcqTotal)}',
                      label: PracticeStrings.mcq,
                    ),
                  ),
                  if (result.writtenTotal > 0) ...[
                    Gap.xs,
                    Expanded(
                      child: _ScoreTile(
                        icon: Icons.edit_rounded,
                        color: AppColors.primary,
                        value:
                            '${PracticeStrings.score(result.writtenScore)} / ${PracticeStrings.score(result.writtenTotal)}',
                        label: PracticeStrings.writtenLabel,
                      ),
                    ),
                  ],
                  Gap.xs,
                  Expanded(
                    child: _ScoreTile(
                      icon: Icons.timer_rounded,
                      color: AppColors.warning,
                      value: time,
                      label: PracticeStrings.time,
                    ),
                  ),
                ],
              ),
              if (result.workOn.isNotEmpty) ...[
                Gap.lg,
                SectionHeader(
                  title: PracticeStrings.thingsToWorkOn(result.workOn.length),
                ),
                Gap.sm,
                for (final item in result.workOn) ...[
                  AppCard(
                    onTap: () => context.push(
                      Routes.answerReview(result.testId, item.questionId),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text(
                            'Q${item.questionNumber}',
                            style: AppText.labelSmall.copyWith(
                              color: AppColors.textSubtle,
                            ),
                          ),
                        ),
                        Gap.xs,
                        Expanded(
                          child: Text(
                            item.concept,
                            style: AppText.labelSmall.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        MasteryBadge(item.level),
                      ],
                    ),
                  ),
                  Gap.xs,
                ],
              ],
              Gap.md,
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: PracticeStrings.discuss,
                trailingArrow: false,
                leading: const Icon(Icons.chat_rounded, size: 20),
                onPressed: () => discussWithTutor(
                  context,
                  setId: result.testId,
                  attemptId: result.attemptId,
                  isPractice: result.isPractice,
                ),
              ),
              if (result.firstQuestionId.isNotEmpty)
                LinkButton(
                  label: PracticeStrings.reviewAll,
                  style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                  onPressed: () => context.push(
                    Routes.answerReview(result.testId, result.firstQuestionId),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              AppAssets.trophy,
              fit: BoxFit.cover,
              alignment: const Alignment(0.6, 0.2),
              excludeFromSemantics: true,
            ),
            Positioned(
              left: 12,
              top: 22,
              child: FloatingTag(
                label: label,
                angle: 3 * math.pi / 180,
                leading: const TagCheck(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          Gap.xs,
          Text(value, style: AppText.label.copyWith(fontSize: 17)),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}
