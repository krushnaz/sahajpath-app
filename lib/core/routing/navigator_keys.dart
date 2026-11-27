import 'package:flutter/widgets.dart';

/// Root navigator. Give a route `parentNavigatorKey: rootNavigatorKey` to show it full screen
/// above the bottom navigation even when its path is nested under a tab.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
