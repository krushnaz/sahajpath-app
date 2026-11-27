import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/widgets/app_bottom_nav.dart';

/// Child app: Home | Learn | Practice | Progress. Each tab keeps its own stack.
class StudentShell extends StatelessWidget {
  const StudentShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const items = [
    AppNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    AppNavItem(
      icon: Icons.play_circle_outline_rounded,
      activeIcon: Icons.play_circle_rounded,
      label: 'Learn',
    ),
    AppNavItem(
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
      label: 'Practice',
    ),
    AppNavItem(
      icon: Icons.insert_chart_outlined_rounded,
      activeIcon: Icons.insert_chart_rounded,
      label: 'Progress',
    ),
  ];

  @override
  Widget build(BuildContext context) =>
      _TabScaffold(shell: shell, items: items);
}

/// Parent app: Home | Reports | Alerts | Settings.
class ParentShell extends StatelessWidget {
  const ParentShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const items = [
    AppNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    AppNavItem(
      icon: Icons.description_outlined,
      activeIcon: Icons.description_rounded,
      label: 'Reports',
    ),
    AppNavItem(
      icon: Icons.notifications_none_rounded,
      activeIcon: Icons.notifications_rounded,
      label: 'Alerts',
    ),
    AppNavItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) =>
      _TabScaffold(shell: shell, items: items);
}

class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.shell, required this.items});

  final StatefulNavigationShell shell;
  final List<AppNavItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: AppBottomNav(
        items: items,
        currentIndex: shell.currentIndex,
        // Re-tapping the current tab returns to its root.
        onTap: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
      ),
    );
  }
}
