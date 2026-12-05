import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/tutor_intro_strings.dart';

/// Warm-up question and its feedback state (same screen, after "Check").
class WarmupQuizPage extends StatelessWidget {
  const WarmupQuizPage({super.key});

  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WarmupQuizCubit, WarmupQuizState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == QuizStatus.finished) {
          context.pushReplacement(Routes.startingPoint);
        }
      },
      builder: (context, state) {
        final question = state.question;
        if (state.status == QuizStatus.loading || question == null) {
          return Scaffold(
            body: state.status == QuizStatus.failure
                ? ErrorView(
                    message: failureMessage(
                      AppLocalizations.of(context),
                      state.failure!,
                    ),
                    onRetry: context.read<WarmupQuizCubit>().load,
                  )
                : const LoadingView(layout: SkeletonLayout.quiz),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.primaryTint,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  progress: state.progress,
                  label: '${state.index + 1}/${state.questions.length}',
                  onClose: () => _close(context),
                ),
                Expanded(
                  // White below the content so the sheet runs into the action bar.
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: SingleChildScrollView(
                      child: ColoredBox(
                        color: AppColors.primaryTint,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _QuestionHeader(question: question),
                            _AnswerSheet(state: state),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                ColoredBox(
                  color: AppColors.surface,
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.xs,
                        AppSpacing.page,
                        0,
                      ),
                      child: _Actions(state: state),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.progress,
    required this.label,
    required this.onClose,
  });

  final double progress;
  final String label;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            tooltip: TutorIntroStrings.close,
            size: 40,
            onPressed: onClose,
          ),
          Gap.md,
          Expanded(child: AppProgressBar(value: progress, height: 8)),
          Gap.md,
          Text(
            label,
            style: AppText.labelSmall.copyWith(color: AppColors.textMuted),
          ),
          Gap.sm,
          LinkButton(
            label: TutorIntroStrings.skip,
            style: AppText.labelSmall,
            onPressed: () => context.go(Routes.home),
          ),
        ],
      ),
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({required this.question});

  final WarmupQuestion question;

  @override
  Widget build(BuildContext context) {
    final interest = question.personalisedFor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (interest != null) ...[
            FloatingTag(
              angle: 2 * math.pi / 180,
              leading: const Text('⭐', style: TextStyle(fontSize: 13)),
              label:
                  '${TutorIntroStrings.becauseYouLove(interest)} '
                  '${TutorIntroStrings.emojiFor(interest)}',
            ),
            Gap.sm,
          ],
          Row(
            children: [
              Expanded(
                child: Overline('${question.subject} · ${question.topic}'),
              ),
              const CircleIconButton(
                icon: Icons.volume_up_outlined,
                tooltip: TutorIntroStrings.readAloud,
                size: 34,
                bordered: false,
                background: AppColors.primarySoft,
                foreground: AppColors.primary,
                // Text-to-speech arrives with the voice module.
                onPressed: null,
              ),
            ],
          ),
          Gap.xs,
          Semantics(
            header: true,
            child: Text(
              question.prompt,
              style: AppText.headline.copyWith(height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerSheet extends StatelessWidget {
  const _AnswerSheet({required this.state});

  final WarmupQuizState state;

  AnswerState _stateFor(int i) {
    final question = state.question!;
    if (state.status == QuizStatus.answering) {
      return i == state.selected ? AnswerState.selected : AnswerState.idle;
    }
    if (i == question.correctIndex) return AnswerState.correct;
    if (i == state.selected) return AnswerState.wrong;
    return AnswerState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final question = state.question!;
    final cubit = context.read<WarmupQuizCubit>();
    final checked = state.status == QuizStatus.checked;
    final letter = TutorIntroStrings.letters[question.correctIndex];
    return Container(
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
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < question.options.length; i++) ...[
            if (i > 0) Gap.xs,
            AnswerOption(
              letter: TutorIntroStrings.letters[i],
              text: question.options[i],
              state: _stateFor(i),
              onTap: checked ? null : () => cubit.select(i),
            ),
          ],
          if (checked) ...[
            Gap.md,
            _Feedback(
              title: state.isCorrect
                  ? TutorIntroStrings.correct
                  : state.unsure
                  ? TutorIntroStrings.revealed(letter)
                  : TutorIntroStrings.notQuite(letter),
              body: question.explanation,
              positive: state.isCorrect,
            ),
          ],
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.title,
    required this.body,
    required this.positive,
  });

  final String title;
  final String body;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? AppColors.success : AppColors.primary;
    return Semantics(
      liveRegion: true,
      child: Callout(
        color: positive ? AppColors.successTint : AppColors.primaryTint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  positive ? Icons.check_circle_rounded : Icons.info_rounded,
                  size: 20,
                  color: color,
                ),
                Gap.xs,
                Expanded(
                  child: Text(
                    title,
                    style: AppText.label.copyWith(
                      color: positive
                          ? AppColors.successDark
                          : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            Gap.xxs,
            Text(body, style: AppText.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state});

  final WarmupQuizState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WarmupQuizCubit>();
    if (state.status == QuizStatus.checked) {
      return Row(
        children: [
          LinkButton(
            label: TutorIntroStrings.why,
            icon: Icons.notes_rounded,
            style: AppText.label,
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text(TutorIntroStrings.whyBody)),
              ),
          ),
          Gap.md,
          Expanded(
            child: PrimaryButton(
              label: state.isLast
                  ? TutorIntroStrings.seeResult
                  : TutorIntroStrings.nextQuestion,
              onPressed: cubit.next,
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        LinkButton(
          label: TutorIntroStrings.notSure,
          style: AppText.label,
          onPressed: cubit.notSure,
        ),
        Gap.lg,
        PrimaryButton(
          label: TutorIntroStrings.check,
          expand: false,
          trailingArrow: false,
          onPressed: state.selected == null ? null : cubit.check,
        ),
      ],
    );
  }
}
