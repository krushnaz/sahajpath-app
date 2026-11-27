import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Selectable pill ("✓ Cricket", "Class 6", "English", filter chips "✓ All 14").
/// Selected: light-blue fill, blue border, check mark, blue text.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.showCheck = true,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? emoji;
  final bool showCheck;

  /// Dense chips are used for filters and inline choices (32dp tall instead of 40dp).
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primary : AppColors.ink;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.primaryTint : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? AppSizes.selectedBorderWidth : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dense ? 12 : 16,
              vertical: dense ? 6 : 9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected && showCheck) ...[
                  Icon(Icons.check_rounded, size: dense ? 14 : 16, color: fg),
                  const SizedBox(width: 4),
                ],
                if (emoji != null) ...[
                  Text(emoji!, style: TextStyle(fontSize: dense ? 12 : 14)),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: (dense ? AppText.caption : AppText.labelSmall)
                      .copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Status pill used across progress and reports.
enum StatusKind {
  mastered,
  improving,
  practising,
  learning,
  needsSupport,
  notStarted,
  info,
  done,
  due,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.kind,
    required this.label,
    this.filled = false,
  });

  final StatusKind kind;
  final String label;

  /// Filled = solid green "Mastered" pill; otherwise tinted.
  final bool filled;

  (Color fg, Color bg, IconData? icon) get _style => switch (kind) {
    StatusKind.mastered => (
      filled ? Colors.white : AppColors.success,
      filled ? AppColors.success : AppColors.successTint,
      Icons.workspace_premium_rounded,
    ),
    StatusKind.improving => (
      AppColors.success,
      AppColors.successTint,
      Icons.trending_up_rounded,
    ),
    StatusKind.practising => (
      AppColors.warningText,
      AppColors.warningTint,
      Icons.edit_rounded,
    ),
    StatusKind.learning => (
      AppColors.primary,
      AppColors.primaryTint,
      Icons.auto_stories_rounded,
    ),
    StatusKind.needsSupport => (
      AppColors.danger,
      AppColors.dangerTint,
      Icons.error_outline_rounded,
    ),
    StatusKind.notStarted => (
      AppColors.textSubtle,
      AppColors.surfaceMuted,
      null,
    ),
    StatusKind.info => (AppColors.primary, AppColors.primaryTint, null),
    StatusKind.done => (AppColors.success, AppColors.successTint, null),
    StatusKind.due => (AppColors.warningText, AppColors.warningTint, null),
  };

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = _style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppText.caption.copyWith(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Plain tinted info pill ("1 due today", "🔥 7-day streak", "Timed · 15 min").
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.label,
    this.background = AppColors.surfaceMuted,
    this.foreground = AppColors.inkSoft,
    this.emoji,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final String? emoji;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          if (emoji != null) ...[
            Text(emoji!, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
