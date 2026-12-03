import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' show RiveNative;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahajpath_app/app/app.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Same bar mode on every screen from launch (the lesson player returns to this after full
  // screen), with visible dark icons until the first screen applies its own style.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemBars);
  // Native renderer for the animated Sahaj tutor. If it cannot start (rare devices), the tutor
  // sheet falls back to its voice-only look.
  await RiveNative.init();
  await configureDependencies(prefs: await SharedPreferences.getInstance());
  runApp(const SahajpathApp());
}
