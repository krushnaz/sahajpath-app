import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/break_reminder/break_reminder.dart';
import 'package:sahajpath_app/app/break_reminder/break_reminder_host.dart';

/// The break dialog appears after the interval on a child-app route, and not on others.
void main() {
  Future<GoRouter> pumpApp(WidgetTester tester, String initial) async {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        for (final path in ['/home', '/parent', '/test/t1/attempt'])
          GoRoute(path: path, builder: (_, _) => Text('page $path')),
      ],
    );
    addTearDown(router.dispose);
    final reminder = BreakReminder(
      now: () => tester.binding.clock.now(),
      interval: const Duration(minutes: 2),
    );
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (_, child) => BreakReminderHost(
          router: router,
          reminder: reminder,
          child: child!,
        ),
      ),
    );
    await tester.pump();
    return router;
  }

  testWidgets('shows a dismissable break dialog in the child app', (
    tester,
  ) async {
    await pumpApp(tester, '/home');
    await tester.pump(const Duration(minutes: 1));
    expect(find.text(BreakReminderStrings.title), findsNothing);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(BreakReminderStrings.title), findsOneWidget);
    await tester.tap(find.text(BreakReminderStrings.ok));
    await tester.pumpAndSettle();
    expect(find.text(BreakReminderStrings.title), findsNothing);
  });

  testWidgets('no reminder outside the child app', (tester) async {
    await pumpApp(tester, '/parent');
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(find.text(BreakReminderStrings.title), findsNothing);
  });

  testWidgets('waits for a test attempt to end', (tester) async {
    final router = await pumpApp(tester, '/test/t1/attempt');
    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();
    expect(find.text(BreakReminderStrings.title), findsNothing);
    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text(BreakReminderStrings.title), findsOneWidget);
  });
}
