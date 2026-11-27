import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';

void main() {
  Future<void> pumpSkeleton(WidgetTester tester, SkeletonLayout layout) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3
      // 40 dp status bar, 20 dp gesture bar.
      ..padding = const FakeViewPadding(top: 120, bottom: 60);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: LoadingView(layout: layout)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  for (final layout in SkeletonLayout.values) {
    testWidgets('${layout.name} skeleton stays below the status bar', (
      tester,
    ) async {
      await pumpSkeleton(tester, layout);
      expect(tester.takeException(), isNull); // no overflow
      final shapes = [
        ...tester.widgetList(find.byType(SkeletonBox)),
        ...tester.widgetList(find.byType(SkeletonCircle)),
      ];
      expect(shapes, isNotEmpty);
      for (final finder in [
        find.byType(SkeletonBox),
        find.byType(SkeletonCircle),
      ]) {
        for (final element in finder.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.localToGlobal(Offset.zero).dy, greaterThanOrEqualTo(40));
        }
      }
    });
  }
}
