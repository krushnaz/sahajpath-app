import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';

/// Badge card: orange ring medallion when earned, grey lock when not.
class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.badge, this.onTap});

  final AchievementBadge badge;
  final VoidCallback? onTap;

  static IconData iconFor(BadgeIcon icon) => switch (icon) {
    BadgeIcon.streak => Icons.bolt_rounded,
    BadgeIcon.quizStar => Icons.star_rounded,
    BadgeIcon.firstDoubt => Icons.chat_bubble_rounded,
    BadgeIcon.earlyBird => Icons.wb_sunny_rounded,
    BadgeIcon.chapterChamp => Icons.emoji_events_rounded,
    BadgeIcon.fractionPro => Icons.bar_chart_rounded,
    BadgeIcon.locked => Icons.lock_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final earned = badge.earned;
    return Semantics(
      label: '${badge.title}, ${badge.caption}${earned ? '' : ', locked'}',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        color: earned ? AppColors.surface : AppColors.background,
        borderColor: earned ? AppColors.border : AppColors.surfaceMuted,
        padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: earned ? AppColors.warningTint : AppColors.surfaceMuted,
                border: earned
                    ? Border.all(color: AppColors.warning, width: 2)
                    : null,
              ),
              child: Icon(
                iconFor(earned ? badge.icon : BadgeIcon.locked),
                size: 28,
                color: earned ? AppColors.warning : AppColors.borderStrong,
              ),
            ),
            Gap.xs,
            Text(
              badge.title,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: earned ? AppColors.ink : AppColors.textSubtle,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              badge.caption,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays badges out three per row with equal-height cards.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges, this.onTap});

  final List<AchievementBadge> badges;
  final ValueChanged<AchievementBadge>? onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <List<AchievementBadge>>[
      for (var i = 0; i < badges.length; i += 3)
        badges.sublist(i, (i + 3).clamp(0, badges.length)),
    ];
    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) Gap.xs,
                    Expanded(
                      child: i < row.length
                          ? BadgeTile(
                              badge: row[i],
                              onTap: onTap == null
                                  ? null
                                  : () => onTap!(row[i]),
                            )
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
