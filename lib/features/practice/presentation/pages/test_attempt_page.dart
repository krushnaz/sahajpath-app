import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/test_attempt_cubit.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';

/// A timed attempt: one question at a time with a question navigator, flags and a countdown.
class TestAttemptPage extends StatelessWidget {
  const TestAttemptPage({super.key});

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(PracticeStrings.leaveTitle, style: AppText.title),
        content: Text(PracticeStrings.leaveBody, style: AppText.bodySmall),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(PracticeStrings.stay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(PracticeStrings.leave),
          ),
        ],
      ),
    );
    if ((leave ?? false) && context.mounted) context.pop();
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    TestAttemptState state,
  ) async {
    final paper = state.paper!;
    final unanswered = paper.questions
        .where((q) => !state.isAnswered(q.id))
        .length;
    final submit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(PracticeStrings.submitTitle, style: AppText.title),
        content: Text(
          PracticeStrings.submitBody(unanswered, state.flagged.length),
          style: AppText.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(PracticeStrings.stay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(PracticeStrings.submitConfirm),
          ),
        ],
      ),
    );
    if ((submit ?? false) && context.mounted) {
      context.read<TestAttemptCubit>().submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<TestAttemptCubit, TestAttemptState>(
      listenWhen: (a, b) =>
          a.status != b.status ||
          a.failure != b.failure ||
          a.timedOut != b.timedOut,
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == AttemptStatus.submitted) {
          final cubit = context.read<TestAttemptCubit>();
          context.pushReplacement(
            cubit.liveMarking
                ? Routes.testChecking(cubit.testId)
                : Routes.testResult(cubit.testId),
          );
        } else if (state.status == AttemptStatus.expired) {
          // Shown in the body ("Start again"); no snackbar.
        } else if (state.timedOut) {
          messenger.showSnackBar(
            const SnackBar(content: Text(PracticeStrings.timeUp)),
          );
        } else if (state.failure != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(failureMessage(l10n, state.failure!))),
          );
        }
      },
      builder: (context, state) {
        final body = switch (state.status) {
          AttemptStatus.loading => const LoadingView(
            layout: SkeletonLayout.quiz,
          ),
          AttemptStatus.failure => ErrorView(
            message: failureMessage(l10n, state.failure!),
            onRetry: () => context.read<TestAttemptCubit>().load(),
          ),
          AttemptStatus.expired => EmptyView(
            icon: Icons.timer_off_rounded,
            title: state.failure?.code == TestRepository.notStartedCode
                ? PracticeStrings.notStartedTitle
                : PracticeStrings.timeUpTitle,
            body: PracticeStrings.startAgainBody,
            action: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrimaryButton(
                  label: PracticeStrings.startAgain,
                  expand: false,
                  onPressed: () => context.read<TestAttemptCubit>().restart(),
                ),
                LinkButton(
                  label: PracticeStrings.backToPractice,
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.practice),
                ),
              ],
            ),
          ),
          _ => _AttemptView(
            state: state,
            onClose: () => _confirmLeave(context),
            onSubmit: () => _confirmSubmit(context, state),
          ),
        };
        return PopScope(
          canPop: state.status != AttemptStatus.inProgress,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmLeave(context);
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(child: body),
          ),
        );
      },
    );
  }
}

class _AttemptView extends StatelessWidget {
  const _AttemptView({
    required this.state,
    required this.onClose,
    required this.onSubmit,
  });

  final TestAttemptState state;
  final VoidCallback onClose;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TestAttemptCubit>();
    final paper = state.paper!;
    final question = state.question!;
    final flagged = state.flagged.contains(question.id);
    final busy = state.status == AttemptStatus.submitting;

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
                tooltip: PracticeStrings.close,
                size: 40,
                onPressed: onClose,
              ),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paper.title,
                      style: AppText.labelSmall.copyWith(fontSize: 15),
                    ),
                    Text(
                      PracticeStrings.questionOf(
                        question.number,
                        paper.questions.length,
                      ),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              _TimerPill(
                time: state.timed ? state.remaining : state.elapsed,
                countdown: state.timed,
                urgent: state.lastMinute,
              ),
            ],
          ),
        ),
        Gap.md,
        Padding(
          padding: AppSpacing.pagePadding,
          child: _QuestionNavigator(state: state, onTap: cubit.goTo),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: question.type.isWritten
                    ? InfoPill(
                        label: question.type == QuestionType.fillBlank
                            ? PracticeStrings.fillMarks(question.marks)
                            : PracticeStrings.shortMarks(question.marks),
                        background: AppColors.primaryTint,
                        foreground: AppColors.primary,
                      )
                    : InfoPill(
                        label: switch (question.type) {
                          QuestionType.multiSelect =>
                            PracticeStrings.multiMarks(question.marks),
                          QuestionType.trueFalse =>
                            PracticeStrings.trueFalseMarks(question.marks),
                          _ => PracticeStrings.mcqMarks(question.marks),
                        },
                      ),
              ),
              Gap.md,
              Text(
                question.prompt,
                style: AppText.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              Gap.md,
              if (!question.type.isWritten)
                for (var i = 0; i < question.options.length; i++) ...[
                  AnswerOption(
                    letter: String.fromCharCode(65 + i),
                    text: question.options[i],
                    state:
                        (question.type == QuestionType.multiSelect
                            ? state.selectedOptions(question.id).contains(i)
                            : state.selectedOption(question.id) == i)
                        ? AnswerState.selected
                        : AnswerState.idle,
                    onTap: busy
                        ? null
                        : () => question.type == QuestionType.multiSelect
                              ? cubit.toggleOption(i)
                              : cubit.chooseOption(i),
                  ),
                  Gap.xs,
                ]
              else
                _WrittenAnswer(
                  key: ValueKey(question.id),
                  question: question,
                  singleLine: question.type == QuestionType.fillBlank,
                  initial: state.answers[question.id] ?? '',
                  onChanged: cubit.writeAnswer,
                ),
              if (state.lastMinute) ...[
                Gap.md,
                Callout(
                  color: AppColors.dangerTint,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      Gap.xs,
                      Expanded(
                        child: Text(
                          PracticeStrings.lastMinute,
                          style: AppText.caption.copyWith(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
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
            AppSpacing.md,
          ),
          child: Row(
            children: [
              LinkButton(
                label: flagged ? PracticeStrings.flagged : PracticeStrings.flag,
                icon: flagged
                    ? Icons.flag_rounded
                    : Icons.outlined_flag_rounded,
                color: flagged ? AppColors.warningText : AppColors.primary,
                style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                onPressed: cubit.toggleFlag,
              ),
              const Spacer(),
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: PracticeStrings.previous,
                size: 52,
                onPressed: state.isFirst ? null : cubit.previous,
                foreground: state.isFirst
                    ? AppColors.textDisabled
                    : AppColors.ink,
              ),
              Gap.sm,
              PrimaryButton(
                expand: false,
                loading: busy,
                label: state.isLast
                    ? PracticeStrings.submit
                    : PracticeStrings.next,
                onPressed: state.isLast ? onSubmit : cubit.next,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({
    required this.time,
    required this.countdown,
    required this.urgent,
  });

  final Duration time;
  final bool countdown;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final color = urgent ? AppColors.danger : AppColors.primary;
    return Semantics(
      liveRegion: urgent,
      label: countdown
          ? 'Time left ${PracticeStrings.clock(time)}'
          : PracticeStrings.elapsed(PracticeStrings.clock(time)),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: urgent ? AppColors.dangerTint : AppColors.primaryTint,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              countdown ? Icons.timer_rounded : Icons.schedule_rounded,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(
              PracticeStrings.clock(time),
              style: AppText.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1…10 boxes: current (blue), answered (light blue), flagged (orange outline), not seen (white).
class _QuestionNavigator extends StatelessWidget {
  const _QuestionNavigator({required this.state, required this.onTap});

  final TestAttemptState state;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final questions = state.paper!.questions;
    return Row(
      children: [
        for (var i = 0; i < questions.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _navBox(questions[i], i)),
        ],
      ],
    );
  }

  Widget _navBox(TestQuestion q, int i) {
    final current = i == state.index;
    final flagged = state.flagged.contains(q.id);
    final answered = state.isAnswered(q.id);
    final (bg, border, fg) = current
        ? (AppColors.primary, AppColors.primary, Colors.white)
        : flagged
        ? (AppColors.warningTint, AppColors.warning, AppColors.warningText)
        : answered
        ? (AppColors.primaryTint, AppColors.primaryTint, AppColors.primary)
        : (AppColors.surface, AppColors.border, AppColors.textMuted);
    return Semantics(
      button: true,
      selected: current,
      label:
          'Question ${q.number}${flagged ? ', flagged' : ''}'
          '${answered ? ', answered' : ''}',
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: border, width: flagged && !current ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onTap(i),
          child: SizedBox(
            height: 28,
            child: Center(
              child: Text(
                '${q.number}',
                style: AppText.caption.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WrittenAnswer extends StatefulWidget {
  const _WrittenAnswer({
    super.key,
    required this.question,
    required this.initial,
    required this.onChanged,
    this.singleLine = false,
  });

  final TestQuestion question;

  /// Fill in the blank: one short line, no word count or voice.
  final bool singleLine;
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_WrittenAnswer> createState() => _WrittenAnswerState();
}

class _WrittenAnswerState extends State<_WrittenAnswer> {
  late final _controller = TextEditingController(text: widget.initial);
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  int get _words => _controller.text
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .length;

  @override
  Widget build(BuildContext context) {
    final target = widget.question.targetWords;
    final single = widget.singleLine;
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _focus]),
      builder: (context, _) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: _focus.hasFocus || _controller.text.isNotEmpty
                ? AppColors.primaryBright
                : AppColors.border,
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              focusNode: _focus,
              minLines: single ? 1 : 4,
              maxLines: single ? 1 : 8,
              maxLength: 2000,
              keyboardType: single
                  ? TextInputType.text
                  : TextInputType.multiline,
              textCapitalization: single
                  ? TextCapitalization.none
                  : TextCapitalization.sentences,
              style: AppText.body.copyWith(color: AppColors.ink),
              decoration: InputDecoration(
                hintText: single
                    ? PracticeStrings.blankHint
                    : PracticeStrings.answerHint,
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              onChanged: widget.onChanged,
            ),
            if (!single)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      target == null
                          ? '$_words words'
                          : PracticeStrings.words(
                              _words,
                              target.min,
                              target.max,
                            ),
                      style: AppText.caption,
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.mic_none_rounded,
                    tooltip: 'Speak your answer',
                    size: 36,
                    bordered: false,
                    background: AppColors.primarySoft,
                    foreground: AppColors.primary,
                    // Voice answers need the backend speech pipeline; not wired yet.
                    onPressed: () => ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(PracticeStrings.voiceSoon),
                        ),
                      ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
