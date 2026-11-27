import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_colors.dart';

/// Spacing scale (dp). The design uses a 4dp grid; screens have 20dp side margins.
abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Horizontal page margin.
  static const page = 20.0;
  static const pagePadding = EdgeInsets.symmetric(horizontal: page);
}

/// Corner radii.
abstract final class AppRadius {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 14.0;
  static const lg = 16.0;
  static const xl = 20.0;

  /// Top corners of the white sheet that sits under an illustration header.
  static const sheet = 32.0;
  static const pill = 999.0;

  static const card = BorderRadius.all(Radius.circular(lg));
  static const button = BorderRadius.all(Radius.circular(md));
}

/// Elevation is expressed as soft shadows; the design avoids Material elevation tints.
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0F151F38), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const floating = [
    BoxShadow(color: Color(0x1F151F38), blurRadius: 20, offset: Offset(0, 6)),
  ];
  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.28),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}

/// Standard sizes.
abstract final class AppSizes {
  static const buttonHeight = 52.0;
  static const fieldHeight = 56.0;
  static const iconButton = 40.0;
  static const bottomNavHeight = 68.0;
  static const borderWidth = 1.0;
  static const selectedBorderWidth = 1.5;
  static const divider = BorderSide(color: AppColors.border);
}
