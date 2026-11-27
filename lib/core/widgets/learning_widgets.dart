import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Dark-green digital blackboard with chalk (Kalam) text. Content is supplied by the tutor;
/// the board only frames it.
class Blackboard extends StatelessWidget {
  const Blackboard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.blackboard,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: const Color(0xFF2B4A3F), width: 2),
      ),
      child: DefaultTextStyle(style: AppText.chalk, child: child),
    );
  }
}

/// "From your textbook · Ch 4, page 58" citation chip. Only render it when the backend returns
/// a real citation — never construct one on the client.
class CitationChip extends StatelessWidget {
  const CitationChip({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryTint,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.menu_book_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: AppText.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum AnswerState { idle, selected, correct, wrong, dimmed }

/// Multiple-choice option row: letter badge + text. Used by warm-up, quick check and tests.
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    required this.state,
    this.onTap,
  });

  final String letter;
  final String text;
  final AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (border, fill, badgeBg, badgeFg, textColor) = switch (state) {
      AnswerState.idle => (
        AppColors.border,
        AppColors.surface,
        AppColors.surfaceMuted,
        AppColors.inkSoft,
        AppColors.ink,
      ),
      AnswerState.selected => (
        AppColors.primary,
        AppColors.primaryTint,
        AppColors.primary,
        Colors.white,
        AppColors.ink,
      ),
      AnswerState.correct => (
        AppColors.success,
        AppColors.successTint,
        AppColors.success,
        Colors.white,
        AppColors.ink,
      ),
      AnswerState.wrong => (
        AppColors.danger,
        AppColors.dangerTint,
        AppColors.danger,
        Colors.white,
        AppColors.ink,
      ),
      AnswerState.dimmed => (
        AppColors.surfaceMuted,
        AppColors.surfaceMuted,
        AppColors.surfaceMuted,
        AppColors.textDisabled,
        AppColors.textDisabled,
      ),
    };
    final emphasised =
        state == AnswerState.selected || state == AnswerState.correct;
    return Semantics(
      selected: emphasised,
      button: onTap != null,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: border, width: emphasised ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    letter,
                    style: AppText.labelSmall.copyWith(color: badgeFg),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    text,
                    style: AppText.labelSmall.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (state == AnswerState.correct)
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.success,
                    size: 22,
                  ),
                if (state == AnswerState.wrong)
                  const Icon(
                    Icons.cancel_outlined,
                    color: AppColors.danger,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated voice waveform bars ("Listening…", "Speaking").
class VoiceWave extends StatefulWidget {
  const VoiceWave({
    super.key,
    this.color = AppColors.primary,
    this.bars = 14,
    this.height = 22,
    this.animate = true,
  });

  final Color color;
  final int bars;
  final double height;
  final bool animate;

  @override
  State<VoiceWave> createState() => _VoiceWaveState();
}

class _VoiceWaveState extends State<VoiceWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const pattern = [0.35, 0.7, 0.5, 1.0, 0.6, 0.85, 0.4, 0.95, 0.55, 0.75];
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.bars; i++)
              Container(
                width: 3,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                height:
                    widget.height *
                    (0.3 +
                        0.7 *
                            ((pattern[i % pattern.length] +
                                    _controller.value * (i.isEven ? 0.4 : -0.4))
                                .clamp(0.2, 1.0))),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Chat bubble for the tutor (white, left) and the child (blue, right).
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.child, required this.fromChild});

  final Widget child;
  final bool fromChild;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: fromChild ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: fromChild ? AppColors.primary : AppColors.surface,
            border: fromChild ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(fromChild ? 16 : 4),
              bottomRight: Radius.circular(fromChild ? 4 : 16),
            ),
          ),
          child: DefaultTextStyle(
            style: AppText.bodySmall.copyWith(
              color: fromChild ? Colors.white : AppColors.ink,
              fontSize: 15,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
