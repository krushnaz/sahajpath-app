import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/app_buttons.dart';

/// Header for pushed list/detail screens: back button, title, optional subtitle and trailing
/// action ("← My doubts / 14 asked this month · all answered").
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.showBack = true,
    this.onBack,
    this.subtitleColor,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showBack;
  final VoidCallback? onBack;
  final Color? subtitleColor;

  /// Shown between the back button and the title (e.g. tutor logo on the chat screen).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (showBack) ...[
            AppBackButton(onPressed: onBack, size: 40),
            const SizedBox(width: AppSpacing.sm),
          ],
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppText.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppText.caption.copyWith(color: subtitleColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Large title used on tab roots ("Learn", "Practice", "Progress", "Settings").
class TabTitle extends StatelessWidget {
  const TabTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.display),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppText.caption),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Plain page: background colour, safe area, optional tinted top band (the design's light
/// blue / green / cream header behind the first block), scrollable body and pinned bottom.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.children,
    this.header,
    this.bottom,
    this.topTint,
    this.topTintHeight = 220,
    this.background = AppColors.background,
    this.padding = AppSpacing.pagePadding,
    this.scrollable = true,
  });

  final List<Widget> children;

  /// Pinned above the scroll area (e.g. [PageHeader]).
  final Widget? header;
  final Widget? bottom;
  final Color? topTint;
  final double topTintHeight;
  final Color background;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          if (topTint != null)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: topTintHeight + MediaQuery.paddingOf(context).top,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: topTint,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.sheet),
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: bottom == null,
            child: Column(
              children: [
                ?header,
                Expanded(
                  child: scrollable
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                          child: body,
                        )
                      : body,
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
          ),
        ],
      ),
    );
  }
}

/// Vertical gap helpers keep spacing on the 4dp grid without magic numbers.
abstract final class Gap {
  static const xxs = SizedBox(height: AppSpacing.xxs, width: AppSpacing.xxs);
  static const xs = SizedBox(height: AppSpacing.xs, width: AppSpacing.xs);
  static const sm = SizedBox(height: AppSpacing.sm, width: AppSpacing.sm);
  static const md = SizedBox(height: AppSpacing.md, width: AppSpacing.md);
  static const lg = SizedBox(height: AppSpacing.lg, width: AppSpacing.lg);
  static const xl = SizedBox(height: AppSpacing.xl, width: AppSpacing.xl);
  static const xxl = SizedBox(height: AppSpacing.xxl, width: AppSpacing.xxl);
}
