import 'package:flutter/material.dart';

/// SahajPath design tokens, measured from the approved app design (Nov 2026).
///
/// Screens must use these names instead of raw hex values so a palette change happens here
/// only. Grouped by role: brand, text, surfaces, status, header tints.
abstract final class AppColors {
  // Brand (from the SahajPath logo).
  static const royalBlue = Color(0xFF0046A0);
  static const sky = Color(0xFF008CFB);
  static const leafGreen = Color(0xFF158112);
  static const sun = Color(0xFFFDB002);
  static const navy = Color(0xFF0C247C);

  // Interactive primary (buttons, links, selected states).
  static const primary = Color(0xFF025BC3);
  static const primaryBright = Color(0xFF0D72E2);
  static const primarySoft = Color(0xFFE0EFFE);
  static const primaryTint = Color(0xFFF1F8FE);

  // Text.
  static const ink = Color(0xFF151F38);
  static const inkSoft = Color(0xFF283249);
  static const textMuted = Color(0xFF555E6F);
  static const textSubtle = Color(0xFF6C7383);
  static const textDisabled = Color(0xFF9BA2B0);
  static const onPrimary = Colors.white;

  // Surfaces and lines.
  static const surface = Colors.white;
  static const background = Color(0xFFF9FAFD);
  static const surfaceMuted = Color(0xFFF1F3F8);
  static const border = Color(0xFFE3E6EE);
  static const borderStrong = Color(0xFFCFD4DF);
  static const deviceFrame = Color(0xFF050F29);

  // Status.
  static const success = Color(0xFF158112);
  static const successDark = Color(0xFF1D7402);
  static const successTint = Color(0xFFEFFBED);
  static const warning = Color(0xFFFC9000);
  static const warningText = Color(0xFFBA5702);
  static const warningTint = Color(0xFFFFFAE8);
  static const danger = Color(0xFFD62334);
  static const dangerTint = Color(0xFFFEF4F3);

  // Illustration header tints (match the illustration artwork backgrounds exactly).
  static const headerSky = Color(0xFFDDEFFD);
  static const headerMint = Color(0xFFE5F7E4);
  static const headerCream = Color(0xFFFDF5DA);

  // Digital blackboard.
  static const blackboard = Color(0xFF132C24);
  static const chalk = Color(0xFFF4F1E8);
  static const chalkYellow = Color(0xFFF7D44C);
  static const chalkGreen = Color(0xFF8FD694);

  // Subject accents (cards on Learn, progress rings).
  static const maths = primary;
  static const science = success;
  static const english = warning;
  static const hindi = primaryBright;
}
