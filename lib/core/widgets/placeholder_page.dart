import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Temporary page for a route whose screen is not built yet. Shows the route name so flow
/// wiring can be checked end to end.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text(name, style: AppText.title)),
    );
  }
}
