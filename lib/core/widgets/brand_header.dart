import 'package:flutter/material.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';

/// The SahajPath logo (mark + wordmark + tagline), as on the splash screen.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.width = 200, this.markOnly = false});

  final double width;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      markOnly ? AppAssets.logoMark : AppAssets.logoFull,
      width: width,
      semanticLabel: AppLocalizations.of(context).appName,
    );
  }
}
