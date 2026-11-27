import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';

/// Small rounded square with a filled glyph ("▶", "☑") as used above parent stats.
class ToneIcon extends StatelessWidget {
  const ToneIcon({
    super.key,
    required this.icon,
    required this.color,
    this.background,
    this.size = 24,
    this.filled = false,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;

  /// Filled = solid colour square with a white glyph.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? color : (background ?? color.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        icon,
        size: size * 0.62,
        color: filled ? Colors.white : color,
      ),
    );
  }
}

/// Grey-tinted stat tile used inside the parent "today" and daily report cards.
class MiniStat extends StatelessWidget {
  const MiniStat({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.background = AppColors.background,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: AppCard(
        color: background,
        borderColor: AppColors.surfaceMuted,
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToneIcon(icon: icon, color: color, filled: true, size: 18),
            Gap.sm,
            Text(
              value,
              style: AppText.title.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(label, style: AppText.caption.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
