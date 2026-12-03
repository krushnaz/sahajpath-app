import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// White rounded card with a hairline border. [selected] gives the blue outline + tint used
/// for "current" items (continue learning, chosen board, active lesson).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.selected = false,
    this.radius = AppRadius.lg,
    this.shadow = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;
  final bool selected;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: selected
          ? const BorderSide(
              color: AppColors.primary,
              width: AppSizes.selectedBorderWidth,
            )
          : borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow ? AppShadows.card : null,
      ),
      child: Material(
        color: selected && color == AppColors.surface
            ? AppColors.primaryTint
            : color,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Rounded square icon tile ("📋" on homework cards, settings row icons).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.background,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Settings-style row: leading icon, title + optional subtitle, trailing value + chevron.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.value,
    this.trailing,
    this.onTap,
    this.titleColor = AppColors.ink,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? value;

  /// Replaces the value + chevron (e.g. a [Switch]).
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: AppColors.inkSoft),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.labelSmall.copyWith(color: titleColor),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppText.caption),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else ...[
              if (value != null)
                Text(
                  value!,
                  style: AppText.caption.copyWith(color: AppColors.inkSoft),
                ),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.inkSoft,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Groups [SettingsRow]s in one bordered card with dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(indent: AppSpacing.md, endIndent: AppSpacing.md),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Small stat tile ("12 min watched", "7 days streak").
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.iconColor = AppColors.primary,
    this.emoji,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color iconColor;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null)
            IconTile(icon: icon!, color: iconColor, size: 22)
          else if (emoji != null)
            Text(emoji!, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(label, style: AppText.caption.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

/// Lesson video thumbnail with a duration badge ("11:30").
class VideoThumbnail extends StatelessWidget {
  const VideoThumbnail({
    super.key,
    required this.image,
    required this.duration,
    this.imageUrl,
    this.width = 96,
    this.height = 56,
  });

  /// Default artwork (asset), shown when there is no [imageUrl] or while it loads/fails.
  final String image;

  /// Uploaded thumbnail (network).
  final String? imageUrl;
  final String duration;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(image, fit: BoxFit.cover, excludeFromSemantics: true),
            if (imageUrl != null)
              Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                // Fades in over the default artwork; a broken link keeps the artwork.
                frameBuilder: (context, child, frame, sync) => sync
                    ? child
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: child,
                      ),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            if (duration.isNotEmpty)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    duration,
                    style: AppText.caption.copyWith(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Circular avatar from an asset, with an optional ring.
class AvatarImage extends StatelessWidget {
  const AvatarImage({
    super.key,
    required this.image,
    this.size = 44,
    this.ringColor,
  });

  final String image;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ringColor == null ? 0 : 3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ringColor?.withValues(alpha: 0.18),
      ),
      child: ClipOval(
        child: Image.asset(
          image,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// Coloured callout ("Stuck on homework?", "Tonight's tip", warnings).
class Callout extends StatelessWidget {
  const Callout({
    super.key,
    required this.child,
    this.color = AppColors.warningTint,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => AppCard(
    color: color,
    borderColor: null,
    onTap: onTap,
    padding: padding,
    child: child,
  );
}

/// Friendly full-width message for empty, offline and error states inside a tab: an icon in a
/// tinted circle, a title, an explanation and an optional action. Callers pass localised text.
class MessageCard extends StatelessWidget {
  const MessageCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.iconColor = AppColors.primary,
    this.iconBackground = AppColors.primarySoft,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppText.title, textAlign: TextAlign.center),
          if (body != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(body!, style: AppText.bodySmall, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            action!,
          ],
        ],
      ),
    );
  }
}
