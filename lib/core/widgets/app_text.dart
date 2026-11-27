import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Two-tone headline: ink text followed by a blue accent ("Let's get **started**").
///
/// Pass parts in reading order; every odd-indexed part is accented, so
/// `['Hi ', 'Aarav', '!\nEnter your PIN']` accents only "Aarav".
class AccentHeadline extends StatelessWidget {
  const AccentHeadline(
    this.parts, {
    super.key,
    this.style,
    this.accent = AppColors.primary,
    this.textAlign = TextAlign.start,
  });

  final List<String> parts;
  final TextStyle? style;
  final Color accent;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppText.display;
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < parts.length; i++)
              TextSpan(
                text: parts[i],
                style: i.isOdd ? base.copyWith(color: accent) : base,
              ),
          ],
        ),
        textAlign: textAlign,
      ),
    );
  }
}

/// Section title with an optional trailing link ("Continue learning   See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.style,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: style ?? AppText.title),
          ),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                actionLabel!,
                style: AppText.labelSmall.copyWith(color: AppColors.primary),
              ),
            ),
          ),
      ],
    );
  }
}

/// Caps overline ("TODAY'S PLAN", "YOUR DATA"). Red for "DANGER ZONE".
class Overline extends StatelessWidget {
  const Overline(this.text, {super.key, this.color = AppColors.primary});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: AppText.overline.copyWith(color: color));
}

/// Inline text with tappable link spans ("By continuing you agree to our **Terms**…").
class LinkedText extends StatelessWidget {
  const LinkedText({
    super.key,
    required this.parts,
    this.style,
    this.textAlign = TextAlign.start,
  });

  /// Plain strings or [TextLink]s, in reading order.
  final List<Object> parts;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppText.caption;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final part in parts)
            if (part is TextLink)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: GestureDetector(
                  onTap: part.onTap,
                  child: Text(
                    part.label,
                    style: base.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              TextSpan(text: '$part'),
        ],
      ),
      textAlign: textAlign,
    );
  }
}

class TextLink {
  const TextLink(this.label, this.onTap);

  final String label;
  final VoidCallback? onTap;
}
