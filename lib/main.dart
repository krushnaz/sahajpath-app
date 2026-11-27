import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahajpath_app/app/app.dart';
import 'package:sahajpath_app/core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(prefs: await SharedPreferences.getInstance());
  runApp(const SahajpathApp());
}
