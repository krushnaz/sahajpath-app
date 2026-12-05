import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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

/// Marks, time and the concepts to work on after a test. Minimal layout: a score ring, one row
/// of numbers, the topics to work on, and the next step. "Discuss mistakes with tutor" shows
/// only when there are mistakes.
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

/// Any lost mark: a "work on" item, fewer correct than asked, or below 100%.
@visibleForTesting
bool hasMistakes(TestResult r) =>
    r.workOn.isNotEmpty ||
    (r.correctCount != null &&
        r.questionCount != null &&
        r.correctCount! < r.questionCount!) ||
    r.percent < 100;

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
    final good = result.percent >= 60;
    final mistakes = hasMistakes(result);
    final markedBy = result.aiMarked
        ? PracticeStrings.checkedByAiTutor
        : result.autoChecked || result.correctCount != null
        ? PracticeStrings.markedAutomatically
        : PracticeStrings.checkedByTutor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            0,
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
                child: Text(
                  result.title,
                  style: AppText.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: AppSpacing.pagePadding,
            children: [
              Gap.sm,
              Center(
                child: _ScoreRing(percent: result.percent, good: good),
              ),
              Gap.md,
              Text(
                good
                    ? PracticeStrings.resultGood(name)
                    : PracticeStrings.resultKeepGoing,
                textAlign: TextAlign.center,
                style: AppText.titleLarge,
              ),
              Gap.xxs,
              Text(
                markedBy,
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
              Gap.lg,
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      if (result.correctCount != null &&
                          result.questionCount != null)
                        _Stat(
                          value:
                              '${result.correctCount}/${result.questionCount}',
                          label: PracticeStrings.correctLabel,
                        )
                      else
                        _Stat(
                          value:
                              '${PracticeStrings.score(result.mcqScore)}/${PracticeStrings.score(result.mcqTotal)}',
                          label: PracticeStrings.mcq,
                        ),
                      if (result.writtenTotal > 0) ...[
                        const VerticalDivider(width: 1),
                        _Stat(
                          value:
                              '${PracticeStrings.score(result.writtenScore)}/${PracticeStrings.score(result.writtenTotal)}',
                          label: PracticeStrings.writtenLabel,
                        ),
                      ],
                      const VerticalDivider(width: 1),
                      _Stat(value: time, label: PracticeStrings.time),
                    ],
                  ),
                ),
              ),
              if (result.autoChecked || result.aiMarked) ...[
                Gap.xs,
                Text(
                  [
                    if (result.aiMarked) PracticeStrings.aiMarkedNote,
                    if (result.autoChecked) PracticeStrings.autoCheckedNote,
                  ].join(' '),
                  style: AppText.caption,
                ),
              ],
              if (result.workOn.isNotEmpty) ...[
                Gap.lg,
                Text(
                  PracticeStrings.thingsToWorkOn(result.workOn.length),
                  style: AppText.label,
                ),
                Gap.xs,
                for (final item in result.workOn)
                  _WorkOnRow(
                    item: item,
                    onTap: () => context.push(
                      Routes.answerReview(result.testId, item.questionId),
                    ),
                  ),
              ],
              if (!mistakes) ...[
                Gap.lg,
                Text(
                  PracticeStrings.noMistakes,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.success),
                ),
              ],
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
              if (mistakes)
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
                )
              else
                PrimaryButton(
                  label: PracticeStrings.resultDone,
                  trailingArrow: false,
                  onPressed: () => _close(context),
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

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.percent, required this.good});

  final int percent;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final color = good ? AppColors.success : AppColors.warning;
    return Semantics(
      label: '$percent percent',
      excludeSemantics: true,
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: (percent / 100).clamp(0, 1).toDouble(),
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: AppColors.surfaceMuted,
            ),
            Center(
              child: Text(
                '$percent%',
                style: AppText.headline.copyWith(fontSize: 32),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: AppText.label.copyWith(fontSize: 17)),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _WorkOnRow extends StatelessWidget {
  const _WorkOnRow({required this.item, required this.onTap});

  final WorkOnItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                'Q${item.questionNumber}',
                style: AppText.labelSmall.copyWith(color: AppColors.textSubtle),
              ),
            ),
            Expanded(child: Text(item.concept, style: AppText.body)),
            MasteryBadge(item.level),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}
