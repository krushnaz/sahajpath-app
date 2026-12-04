import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/discuss_with_tutor.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';

/// One marked answer: the child's answer, each rubric point and the textbook source.
class AnswerReviewPage extends StatelessWidget {
  const AnswerReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<AnswerReviewCubit, AnswerReview>(
          skeleton: SkeletonLayout.quiz,
          builder: (context, review) => _ReviewView(review: review),
        ),
      ),
    );
  }
}

class _ReviewView extends StatelessWidget {
  const _ReviewView({required this.review});

  final AnswerReview review;

  void _showModelAnswer(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(PracticeStrings.modelAnswer, style: AppText.title),
              Gap.sm,
              Text(
                review.modelAnswer,
                style: AppText.body.copyWith(color: AppColors.ink),
              ),
              if (review.citation != null) ...[
                Gap.md,
                CitationChip(
                  label: PracticeStrings.fromTextbook(review.citation!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final written = review.type.isWritten;
    final next = review.nextQuestionId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: PracticeStrings.reviewTitle,
          subtitle: PracticeStrings.reviewSubtitle(
            review.number,
            review.totalQuestions,
            written,
          ),
          trailing: InfoPill(
            label:
                '${PracticeStrings.score(review.score)} / ${PracticeStrings.score(review.maxScore)}',
            background: review.score >= review.maxScore
                ? AppColors.success
                : review.score == 0
                ? AppColors.danger
                : AppColors.warning,
            foreground: review.score >= review.maxScore || review.score == 0
                ? Colors.white
                : AppColors.ink,
          ),
        ),
        Expanded(
          child: ListView(
            padding: AppSpacing.pagePadding,
            children: [
              Text(review.prompt, style: AppText.title.copyWith(fontSize: 19)),
              Gap.md,
              const Overline(
                PracticeStrings.yourAnswer,
                color: AppColors.textSubtle,
              ),
              Gap.xs,
              AppCard(
                child: review.answer.isEmpty
                    ? Text(
                        PracticeStrings.skipped,
                        style: AppText.body.copyWith(
                          color: AppColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      )
                    : _HighlightedAnswer(
                        answer: review.answer,
                        credited: review.creditedPhrase,
                      ),
              ),
              Gap.md,
              const Overline(
                PracticeStrings.howMarked,
                color: AppColors.textSubtle,
              ),
              Gap.xs,
              if (review.aiMarking case final ai?)
                _AiMarkingView(marking: ai)
              else
                for (final point in review.points) ...[
                  _MarkingPointTile(point: point),
                  Gap.xs,
                ],
              if (review.isCorrect == false &&
                  review.correctAnswer != null &&
                  review.type != QuestionType.shortAnswer) ...[
                Gap.sm,
                const Overline(
                  PracticeStrings.correctAnswer,
                  color: AppColors.textSubtle,
                ),
                Gap.xs,
                AppCard(
                  color: AppColors.successTint,
                  borderColor: null,
                  child: Text(
                    review.correctAnswer!,
                    style: AppText.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (review.explanation != null) ...[
                Gap.md,
                const Overline(
                  PracticeStrings.explanation,
                  color: AppColors.textSubtle,
                ),
                Gap.xs,
                Text(
                  review.explanation!,
                  style: AppText.body.copyWith(color: AppColors.ink),
                ),
              ],
              if (review.autoChecked) ...[
                Gap.md,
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
                          PracticeStrings.autoCheckedReview,
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (review.citation != null) ...[
                Gap.sm,
                Align(
                  alignment: Alignment.centerLeft,
                  child: CitationChip(
                    label: PracticeStrings.fromTextbook(review.citation!),
                  ),
                ),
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
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (review.modelAnswer.isNotEmpty) ...[
                SecondaryButton(
                  label: PracticeStrings.modelAnswer,
                  onPressed: () => _showModelAnswer(context),
                ),
                Gap.xs,
              ],
              if (next != null) ...[
                SecondaryButton(
                  label: PracticeStrings.nextQuestion,
                  onPressed: () => context.pushReplacement(
                    Routes.answerReview(review.testId, next),
                  ),
                ),
                Gap.xs,
              ],
              PrimaryButton(
                label: PracticeStrings.askWhy,
                trailingArrow: false,
                leading: const Icon(Icons.chat_rounded, size: 20),
                onPressed: () => discussWithTutor(
                  context,
                  setId: review.testId,
                  attemptId: review.attemptId,
                  isPractice: review.isPractice,
                  questionId: review.questionId,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// AI marking of a written answer: the tutor's feedback in simple words, each marking-guide
/// point (✓ / ✗ with the tutor's comment) and the mistakes to fix. Text comes from the server.
class _AiMarkingView extends StatelessWidget {
  const _AiMarkingView({required this.marking});

  final AiMarking marking;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (marking.feedback.isNotEmpty) ...[
          Callout(
            color: AppColors.primaryTint,
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.chat_bubble_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                Gap.sm,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        PracticeStrings.tutorSays,
                        style: AppText.labelSmall.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        marking.feedback,
                        style: AppText.body.copyWith(color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Gap.xs,
        ],
        for (final c in marking.criteria) ...[
          _CriterionTile(criterion: c),
          Gap.xs,
        ],
        if (marking.mistakes.isNotEmpty) ...[
          Gap.sm,
          const Overline(
            PracticeStrings.thingsToFix,
            color: AppColors.textSubtle,
          ),
          Gap.xs,
          for (final m in marking.mistakes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.edit_note_rounded,
                      size: 18,
                      color: AppColors.warningText,
                    ),
                  ),
                  Gap.xs,
                  Expanded(
                    child: Text(
                      m,
                      style: AppText.body.copyWith(color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
        Gap.xs,
        Text(PracticeStrings.aiMarkedReview, style: AppText.caption),
      ],
    );
  }
}

class _CriterionTile extends StatelessWidget {
  const _CriterionTile({required this.criterion});

  final AiCriterion criterion;

  @override
  Widget build(BuildContext context) {
    final met = criterion.met;
    final fg = met ? AppColors.success : AppColors.danger;
    return Semantics(
      label: PracticeStrings.criterionLabel(criterion.criterion, met),
      excludeSemantics: true,
      child: Callout(
        color: met ? AppColors.successTint : AppColors.dangerTint,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              met ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 20,
              color: fg,
            ),
            Gap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    criterion.criterion,
                    style: AppText.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  if (criterion.comment.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      criterion.comment,
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighlightedAnswer extends StatelessWidget {
  const _HighlightedAnswer({required this.answer, this.credited});

  final String answer;
  final String? credited;

  @override
  Widget build(BuildContext context) {
    final base = AppText.body.copyWith(color: AppColors.ink);
    final phrase = credited;
    final start = phrase == null ? -1 : answer.indexOf(phrase);
    if (start < 0) return Text(answer, style: base);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: answer.substring(0, start)),
          TextSpan(
            text: phrase,
            style: base.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(text: answer.substring(start + phrase!.length)),
        ],
      ),
    );
  }
}

class _MarkingPointTile extends StatelessWidget {
  const _MarkingPointTile({required this.point});

  final MarkingPoint point;

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg, sign) = switch (point.outcome) {
      MarkOutcome.awarded => (
        Icons.check_circle_rounded,
        AppColors.success,
        AppColors.successTint,
        '+',
      ),
      MarkOutcome.partial => (
        Icons.error_rounded,
        AppColors.warning,
        AppColors.warningTint,
        '+',
      ),
      MarkOutcome.missed => (
        Icons.cancel_rounded,
        AppColors.danger,
        AppColors.dangerTint,
        '',
      ),
    };
    final marksColor = point.outcome == MarkOutcome.partial
        ? AppColors.warningText
        : fg;
    return Callout(
      color: bg,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          Gap.sm,
          Expanded(
            child: Text(
              point.text,
              style: AppText.labelSmall.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
          Gap.xs,
          Text(
            point.marks == 0
                ? '0'
                : '$sign${PracticeStrings.score(point.marks)}',
            style: AppText.labelSmall.copyWith(
              color: marksColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
