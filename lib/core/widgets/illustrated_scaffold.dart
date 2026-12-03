import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// The design's signature layout: a tinted illustration header with floating tags, and a white
/// sheet with rounded top corners that holds the content. A pinned [bottom] (usually a
/// [PrimaryButton]) stays above the keyboard and the system gesture bar.
///
/// Used by onboarding, sign-in, child setup, PIN, tutor intro and result screens.
class IllustratedScaffold extends StatelessWidget {
  const IllustratedScaffold({
    super.key,
    required this.illustration,
    required this.headerColor,
    required this.body,
    this.bottom,
    this.leading,
    this.trailing,
    this.tags = const [],
    this.headerHeight = 260,
    this.illustrationFit = BoxFit.cover,
    this.illustrationAlignment = Alignment.bottomCenter,
    this.scrollable = true,
    this.bodyPadding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xl,
      AppSpacing.page,
      AppSpacing.md,
    ),
  });

  /// Asset path of the header artwork.
  final String illustration;
  final Color headerColor;
  final Widget body;
  final Widget? bottom;

  /// Top-left control (usually [AppBackButton]).
  final Widget? leading;

  /// Top-right control (e.g. [StepPill]).
  final Widget? trailing;

  /// Floating tags placed over the header, each with its own position.
  final List<PositionedTag> tags;
  final double headerHeight;
  final BoxFit illustrationFit;
  final Alignment illustrationAlignment;
  final bool scrollable;
  final EdgeInsets bodyPadding;

  static const _sheetOverlap = 28.0;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final header = SizedBox(
      height: headerHeight + topInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: headerColor),
          Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Image.asset(
              illustration,
              fit: illustrationFit,
              alignment: illustrationAlignment,
              excludeFromSemantics: true,
              // Fades the artwork in over the tinted header once decoded, instead of
              // popping in after a blank frame on slower devices.
              frameBuilder: (context, child, frame, sync) => sync
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      child: child,
                    ),
            ),
          ),
          for (final tag in tags)
            Positioned(
              left: tag.left,
              right: tag.right,
              top: topInset + tag.top,
              child: tag.child,
            ),
        ],
      ),
    );

    final sheet = Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: bodyPadding,
      child: body,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Transform.translate(
          offset: const Offset(0, -_sheetOverlap),
          child: sheet,
        ),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: scrollable
                    ? SingleChildScrollView(child: content)
                    : content,
              ),
              if (bottom != null)
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.xs,
                      AppSpacing.page,
                      0,
                    ),
                    child: bottom,
                  ),
                ),
            ],
          ),
          // Back / step controls stay fixed at the top while the content scrolls under them.
          if (leading != null || trailing != null)
            Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              top: topInset + AppSpacing.xs,
              child: Row(children: [?leading, const Spacer(), ?trailing]),
            ),
        ],
      ),
    );
  }
}

/// A floating tag placed in an [IllustratedScaffold] header.
class PositionedTag {
  const PositionedTag({
    required this.top,
    required this.child,
    this.left,
    this.right,
  });

  final double top;
  final double? left;
  final double? right;
  final Widget child;
}

/// White rounded label floating over an illustration ("Your textbook", "Step 1 of 6").
/// [angle] in radians reproduces the slight tilt used in the design.
class FloatingTag extends StatelessWidget {
  const FloatingTag({
    super.key,
    required this.label,
    this.leading,
    this.emoji,
    this.angle = 0,
    this.background = AppColors.surface,
    this.foreground = AppColors.ink,
  });

  final String label;
  final Widget? leading;
  final String? emoji;
  final double angle;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 6)],
            Text(
              label,
              style: AppText.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (emoji != null) ...[
              const SizedBox(width: 4),
              Text(emoji!, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small green check badge used inside floating tags ("✓ Matches the school textbook").
class TagCheck extends StatelessWidget {
  const TagCheck({super.key, this.color = AppColors.success});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.check_rounded, size: 11, color: color),
    );
  }
}
