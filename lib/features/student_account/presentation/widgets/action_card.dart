import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';

enum ActionTone { info, warning, danger }

/// Notification / alert card: tinted status icon, title, body, time and one tonal action.
/// Shared by the child's Notifications and the parent's Alerts (candidate for core/widgets).
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.tone,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.actionLabel,
    required this.onAction,
    this.titleEmoji,
    this.unread = false,
  });

  final ActionTone tone;
  final String title;
  final String? titleEmoji;
  final String body;
  final String timeLabel;
  final String actionLabel;
  final VoidCallback onAction;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final (color, tint, icon) = switch (tone) {
      ActionTone.info => (
        AppColors.primary,
        AppColors.primaryTint,
        Icons.error_rounded,
      ),
      ActionTone.warning => (
        AppColors.warning,
        AppColors.warningTint,
        Icons.watch_later_rounded,
      ),
      ActionTone.danger => (
        AppColors.danger,
        AppColors.dangerTint,
        Icons.warning_rounded,
      ),
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: title,
                    children: [
                      if (titleEmoji != null) TextSpan(text: ' $titleEmoji'),
                    ],
                  ),
                  style: AppText.labelSmall.copyWith(
                    fontSize: 15,
                    fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(body, style: AppText.bodySmall),
                Gap.xs,
                Row(
                  children: [
                    Expanded(child: Text(timeLabel, style: AppText.caption)),
                    PillButton(
                      label: actionLabel,
                      tonal: true,
                      onPressed: onAction,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
