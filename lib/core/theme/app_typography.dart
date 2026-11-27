import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_colors.dart';

/// Type scale from the design (Plus Jakarta Sans; Kalam for the blackboard).
///
/// Sizes are design dp on a 360dp-wide screen. Names describe the role, not the size, so a
/// screen picks `AppText.title` rather than "18 bold".
abstract final class AppText {
  static const fontFamily = 'PlusJakartaSans';
  static const chalkFamily = 'Kalam';

  /// Devanagari / Bengali glyphs are not in Plus Jakarta Sans; Android falls back to Noto.
  static const fallback = [
    'Noto Sans Devanagari',
    'Noto Sans Bengali',
    'sans-serif',
  ];

  static const _base = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fallback,
    color: AppColors.ink,
    height: 1.3,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 32 / ExtraBold — screen headline ("Let's get started").
  static final display = _base.copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.6,
  );

  /// 24 / ExtraBold — large numbers and secondary headlines ("82% — Shabash").
  static final headline = _base.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.4,
  );

  /// 20 / Bold — card headline ("2 of 4 done"), question text.
  static final titleLarge = _base.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
  );

  /// 18 / Bold — section titles ("Continue learning"), app-bar titles.
  static final title = _base.copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  /// 16 / SemiBold — buttons, list item titles.
  static final label = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  /// 16 / Regular — body copy under headlines.
  static final body = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    height: 1.45,
  );

  /// 14 / SemiBold — card titles, field labels, chip text.
  static final labelSmall = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// 14 / Regular — secondary body.
  static final bodySmall = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    height: 1.4,
  );

  /// 12 / Medium — meta lines ("Science · Resume at 4:12"), captions, nav labels.
  static final caption = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSubtle,
  );

  /// 11 / Bold caps — overlines ("TODAY'S PLAN", "SCIENCE · CHAPTER 4").
  static final overline = _base.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: AppColors.primary,
  );

  /// Handwriting for the digital blackboard.
  static const chalk = TextStyle(
    fontFamily: chalkFamily,
    // Kalam lacks maths symbols (∠, ✓); fall back to the system fonts for those glyphs.
    fontFamilyFallback: ['Noto Sans Math', 'Noto Sans Symbols', 'sans-serif'],
    fontSize: 18,
    color: AppColors.chalk,
    height: 1.35,
  );
}
