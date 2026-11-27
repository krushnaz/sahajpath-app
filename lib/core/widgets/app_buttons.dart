import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Full-width primary action ("Continue →"). Shows a spinner and ignores taps while [loading].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.trailingArrow = true,
    this.leading,
    this.expand = true,
    this.color = AppColors.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool trailingArrow;

  /// Optional icon before the label (e.g. the doubt icon on "Ask a doubt").
  final Widget? leading;
  final bool expand;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        minimumSize: expand
            ? const Size.fromHeight(AppSizes.buttonHeight)
            : const Size(0, AppSizes.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      ),
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                if (trailingArrow) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ],
            ),
    );
    return Semantics(button: true, enabled: enabled, child: button);
  }
}

/// White outlined button ("Model answer", "Withdraw consent").
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.expand = true,
    this.foreground = AppColors.ink,
    this.height = AppSizes.buttonHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final bool expand;
  final Color foreground;
  final double height;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        minimumSize: expand ? Size.fromHeight(height) : Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// Blue text action ("Skip", "Explain it differently", "Add another child").
class LinkButton extends StatelessWidget {
  const LinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.primary,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
          Flexible(
            child: Text(
              label,
              style: (style ?? AppText.labelSmall).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small filled pill button used inside cards ("Start", "Go", "Resume", "View test").
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tonal = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Tonal = light blue background with blue text (e.g. "Study now", "See badge").
  final bool tonal;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: tonal ? AppColors.primarySoft : AppColors.primary,
        foregroundColor: tonal ? AppColors.primary : Colors.white,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppText.labelSmall.copyWith(fontSize: 13),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 4)],
          Text(label),
        ],
      ),
    );
  }
}

/// White circular icon button (back arrow, search, close, edit) with a hairline border.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 44,
    this.background = AppColors.surface,
    this.foreground = AppColors.ink,
    this.bordered = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color background;
  final Color foreground;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: bordered
              ? const BorderSide(color: AppColors.border)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * 0.48, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// Back arrow used on every pushed screen. Pops, or runs [onPressed] when given.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed, this.size = 44});

  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: Icons.arrow_back_rounded,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      size: size,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}

/// Round blue "next" button with a progress arc, used on the onboarding carousel.
class ProgressNextButton extends StatelessWidget {
  const ProgressNextButton({
    super.key,
    required this.progress,
    required this.onPressed,
    required this.tooltip,
  });

  final double progress;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 56,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 2.5,
              color: AppColors.primary,
              backgroundColor: AppColors.primarySoft,
            ),
          ),
          CircleIconButton(
            icon: Icons.arrow_forward_rounded,
            tooltip: tooltip,
            size: 44,
            bordered: false,
            background: AppColors.primary,
            foreground: Colors.white,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}
