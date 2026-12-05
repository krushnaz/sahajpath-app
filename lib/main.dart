import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' show RiveNative;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahajpath_app/app/app.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/notifications/push/firebase_push_messaging.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Same bar mode on every screen from launch (the lesson player returns to this after full
  // screen), with visible dark icons until the first screen applies its own style.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemBars);
  // Phone layouts are portrait; only the lesson video's full screen turns landscape (and back).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Native renderer for the animated Sahaj tutor. If it cannot start (rare devices), the tutor
  // sheet falls back to its voice-only look.
  await RiveNative.init();
  // Push notifications (Full Step 5), real mode only. If Firebase cannot start the app runs
  // without push (inbox only).
  final pushReady = !AppConfig.useMockData && await initializeFirebasePush();
  await configureDependencies(
    prefs: await SharedPreferences.getInstance(),
    pushMessaging: pushReady ? FirebasePushMessaging() : null,
  );
  runApp(const SahajpathApp());
}
