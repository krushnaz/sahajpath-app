import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/board_view.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_glyphs.dart';

/// White sheet with rounded top and drag handle that rises over the lesson.
class LessonSheet extends StatelessWidget {
  const LessonSheet({super.key, required this.child, required this.maxHeight});

  final Widget child;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 14),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "What's your doubt?": text field, voice listening pill, common doubts.
class AskDoubtSheet extends StatefulWidget {
  const AskDoubtSheet({super.key, required this.state});

  final LessonState state;

  @override
  State<AskDoubtSheet> createState() => _AskDoubtSheetState();
}

class _AskDoubtSheetState extends State<AskDoubtSheet> {
  late final _controller = TextEditingController(text: widget.state.draft);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(AskDoubtSheet old) {
    super.didUpdateWidget(old);
    if (widget.state.draft != _controller.text) {
      _controller.text = widget.state.draft;
    }
    if (old.state.askMode != widget.state.askMode &&
        widget.state.askMode == DoubtInputMode.typed) {
      _focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<LessonCubit>();
    final lesson = state.lesson!;
    final voice = state.askMode == DoubtInputMode.voice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoPill(
          label: LessonStrings.about(lesson.title, state.position),
          icon: Icons.smart_display_rounded,
          background: AppColors.primaryTint,
          foreground: AppColors.primary,
        ),
        Gap.md,
        Text(LessonStrings.whatsYourDoubt, style: AppText.titleLarge),
        Gap.md,
        TextField(
          controller: _controller,
          focusNode: _focus,
          minLines: 2,
          maxLines: 4,
          maxLength: 300,
          textInputAction: TextInputAction.send,
          onChanged: cubit.setDraft,
          onSubmitted: (_) => cubit.submitDoubt(),
          style: AppText.title.copyWith(fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: LessonStrings.doubtHint,
            counterText: '',
            fillColor: AppColors.primaryTint.withValues(alpha: 0.6),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: const BorderSide(
                color: AppColors.primaryBright,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: const BorderSide(
                color: AppColors.primaryBright,
                width: 1.5,
              ),
            ),
            suffixIcon: state.draft.trim().isEmpty
                ? null
                : IconButton(
                    tooltip: LessonStrings.send,
                    onPressed: cubit.submitDoubt,
                    icon: const Icon(
                      Icons.arrow_upward_rounded,
                      color: AppColors.primary,
                    ),
                  ),
          ),
        ),
        if (voice) ...[
          Gap.md,
          Center(
            child: VoiceWave(
              color: AppColors.success,
              bars: 18,
              animate: state.listening,
            ),
          ),
          Gap.md,
          Center(
            child: _ListeningPill(
              listening: state.listening,
              onTap: state.listening
                  ? cubit.stopListening
                  : cubit.startListening,
            ),
          ),
        ],
        Gap.lg,
        Text(LessonStrings.orTapCommon, style: AppText.caption),
        Gap.xs,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final doubt in lesson.commonDoubts)
              SelectChip(
                label: doubt,
                selected: false,
                dense: true,
                onTap: () => cubit.submitDoubt(doubt),
              ),
          ],
        ),
        Gap.md,
        Row(
          children: [
            if (voice)
              _IconLink(
                label: LessonStrings.typeInstead,
                icon: const DoubtGlyph(color: AppColors.primary),
                onPressed: cubit.useTyping,
              ),
            const Spacer(),
            LinkButton(
              label: LessonStrings.cancel,
              style: AppText.label,
              onPressed: cubit.cancelAsk,
            ),
          ],
        ),
      ],
    );
  }
}

class _IconLink extends StatelessWidget {
  const _IconLink({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 8),
          Text(label, style: AppText.label.copyWith(color: AppColors.primary)),
        ],
      ),
    );
  }
}

/// Blue pill with a brand-gradient ring: "🎙 Listening…". Voice capture itself is a later
/// layer (record + backend speech-to-text); this is the designed UI state only.
class _ListeningPill extends StatelessWidget {
  const _ListeningPill({required this.listening, required this.onTap});

  final bool listening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: listening ? LessonStrings.listening : LessonStrings.tapToSpeak,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: const LinearGradient(
              colors: [AppColors.sky, AppColors.leafGreen, AppColors.sun],
            ),
          ),
          child: Container(
            height: 52,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic_none_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  listening
                      ? LessonStrings.listening
                      : LessonStrings.tapToSpeak,
                  style: AppText.label.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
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

/// The tutor's answer: header, the child's question, blackboard, citation and actions.
class AnswerSheet extends StatelessWidget {
  const AnswerSheet({super.key, required this.state});

  final LessonState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonCubit>();
    final answer = state.answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TutorHeader(working: state.answering),
        Gap.md,
        if (state.askedQuestion != null)
          ChatBubble(
            fromChild: true,
            child: Text(
              state.askedQuestion!,
              style: AppText.label.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        Gap.md,
        if (answer == null)
          const SizedBox(
            height: 220,
            child: Blackboard(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.chalk),
              ),
            ),
          )
        else ...[
          BoardView(explanation: answer),
          if (answer.citation != null) ...[
            Gap.sm,
            Align(
              alignment: Alignment.centerLeft,
              child: CitationChip(label: answer.citation!.label),
            ),
          ],
        ],
        Gap.md,
        PrimaryButton(
          label: LessonStrings.gotItResume,
          trailingArrow: false,
          leading: const Icon(Icons.play_arrow_rounded, size: 20),
          onPressed: answer == null ? null : cubit.resumeAfterAnswer,
        ),
        Center(
          child: LinkButton(
            label: LessonStrings.explainDifferently,
            icon: Icons.sync_rounded,
            style: AppText.label,
            onPressed: answer == null ? null : cubit.explainDifferently,
          ),
        ),
      ],
    );
  }
}

/// Tutor avatar, "Your tutor · Explaining…", voice wave and speaker icon.
class TutorHeader extends StatelessWidget {
  const TutorHeader({super.key, required this.working});

  /// True while the answer is being prepared.
  final bool working;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Image.asset(AppAssets.logoMark, excludeFromSemantics: true),
        ),
        Gap.sm,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LessonStrings.yourTutor, style: AppText.labelSmall),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  working ? LessonStrings.thinking : LessonStrings.explaining,
                  style: AppText.caption.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ],
        ),
        const Spacer(),
        VoiceWave(bars: 16, height: 24, animate: !working),
        Gap.xs,
        const Icon(
          Icons.volume_up_outlined,
          size: 20,
          color: AppColors.inkSoft,
        ),
      ],
    );
  }
}

/// No-marks quick check with options, then the result.
class QuickCheckSheet extends StatelessWidget {
  const QuickCheckSheet({super.key, required this.state});

  final LessonState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonCubit>();
    final check = state.currentCheck!;
    final total = state.lesson!.quickChecks.length;
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
    AnswerState optionState(int i) {
      if (!state.checkSubmitted) {
        return i == state.selectedOption
            ? AnswerState.selected
            : AnswerState.idle;
      }
      if (i == check.correctIndex) return AnswerState.correct;
      if (i == state.selectedOption) return AnswerState.wrong;
      return AnswerState.dimmed;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InfoPill(
              label: LessonStrings.quickCheckOf(state.checkIndex! + 1, total),
              icon: Icons.bolt_rounded,
              background: AppColors.warningTint,
              foreground: AppColors.warningText,
            ),
            const Spacer(),
            Text(LessonStrings.noMarks, style: AppText.caption),
          ],
        ),
        Gap.md,
        Text(check.question, style: AppText.title),
        Gap.md,
        for (var i = 0; i < check.options.length; i++) ...[
          AnswerOption(
            letter: letters[i],
            text: check.options[i],
            state: optionState(i),
            onTap: state.checkSubmitted ? null : () => cubit.selectOption(i),
          ),
          Gap.xs,
        ],
        if (state.checkSubmitted) ...[
          Gap.xs,
          Text(
            state.checkCorrect ? LessonStrings.correct : LessonStrings.notQuite,
            style: AppText.labelSmall.copyWith(
              color: state.checkCorrect ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
        Gap.sm,
        Row(
          children: [
            Gap.xs,
            LinkButton(
              label: LessonStrings.rewatch,
              icon: Icons.sync_rounded,
              style: AppText.label,
              onPressed: cubit.rewatch,
            ),
            Gap.lg,
            SizedBox(
              width: 112,
              child: PrimaryButton(
                label: state.checkSubmitted
                    ? LessonStrings.continueLabel
                    : LessonStrings.check,
                trailingArrow: false,
                onPressed: state.checkSubmitted
                    ? cubit.continueAfterCheck
                    : (state.selectedOption == null ? null : cubit.submitCheck),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Live voice used up for today; typed doubts still work.
class DailyLimitSheet extends StatelessWidget {
  const DailyLimitSheet({
    super.key,
    required this.state,
    required this.onAskParent,
  });

  final LessonState state;
  final VoidCallback onAskParent;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonCubit>();
    final limits = state.limits!;
    Widget row(IconData icon, Color color, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          Gap.sm,
          Expanded(
            child: Text(
              text,
              style: AppText.bodySmall.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: IconTile(
            icon: Icons.watch_rounded,
            size: 54,
            background: AppColors.primaryTint,
          ),
        ),
        Gap.md,
        Text(LessonStrings.limitTitle, style: AppText.titleLarge),
        Gap.xs,
        Text(
          LessonStrings.limitBody(limits.liveVoiceDaily.inMinutes),
          style: AppText.body,
        ),
        Gap.md,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              row(
                Icons.check_circle_rounded,
                AppColors.success,
                LessonStrings.typedStillWork,
              ),
              row(
                Icons.check_circle_rounded,
                AppColors.success,
                LessonStrings.videosStillWork,
              ),
              row(
                Icons.schedule_rounded,
                AppColors.primary,
                LessonStrings.voiceBack(limits.liveVoiceResetsAt),
              ),
            ],
          ),
        ),
        Gap.md,
        PrimaryButton(
          label: LessonStrings.typeMyDoubt,
          trailingArrow: false,
          leading: const Icon(Icons.keyboard_alt_outlined, size: 20),
          onPressed: () => cubit.openAsk(mode: DoubtInputMode.typed),
        ),
        Center(
          child: LinkButton(
            label: LessonStrings.askParent,
            style: AppText.label,
            onPressed: onAskParent,
          ),
        ),
      ],
    );
  }
}

/// "Time for a quick break" dialog with a 5:00 countdown.
class BreakDialog extends StatelessWidget {
  const BreakDialog({super.key, required this.state});

  final LessonState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonCubit>();
    final limits = state.limits!;
    final onBreak = state.breakStatus == BreakStatus.onBreak;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.warningTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer_outlined,
              color: AppColors.warning,
              size: 32,
            ),
          ),
          Gap.lg,
          Semantics(
            header: true,
            child: Text(
              onBreak ? LessonStrings.onBreakTitle : LessonStrings.breakTitle,
              style: AppText.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          Gap.xs,
          Text(
            onBreak
                ? LessonStrings.onBreakBody
                : LessonStrings.breakBody(state.studied.inMinutes),
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
          Gap.md,
          Text(
            LessonStrings.countdown(state.breakLeft),
            style: AppText.display.copyWith(color: AppColors.warningText),
          ),
          Gap.md,
          if (onBreak)
            SecondaryButton(
              label: LessonStrings.endBreak,
              onPressed: cubit.endBreak,
            )
          else ...[
            PrimaryButton(
              label: LessonStrings.startBreak(limits.breakLength.inMinutes),
              trailingArrow: false,
              onPressed: cubit.startBreak,
            ),
            Gap.xxs,
            LinkButton(
              label: LessonStrings.keepGoing(limits.snooze.inMinutes),
              style: AppText.label,
              onPressed: cubit.snoozeBreak,
            ),
          ],
        ],
      ),
    );
  }
}
