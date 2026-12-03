import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/app/app.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/storage/secure_store.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_http.dart';
import 'support/screenshot.dart' show loadAppFonts;

/// Drives the real widget tree, router, cubits and repositories end to end.
void main() {
  /// Pumps frames for a while instead of pumpAndSettle: some screens run endless animations
  /// (voice waves, timers), which would never settle.
  Future<void> settle(WidgetTester tester, [int frames = 12]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> bootMock(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    await configureDependencies(
      prefs: await SharedPreferences.getInstance(),
      secureStore: MemorySecureStore(),
      useMockData: true,
    );
    await tester.pumpWidget(const SahajpathApp(splashDuration: Duration.zero));
    await settle(tester);
  }

  testWidgets(
    'demo mode: welcome → phone → code → profile chooser → PIN → child home → tabs',
    (tester) async {
      await bootMock(tester);

      // First launch shows the carousel; Skip goes to sign-in.
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await settle(tester);
      expect(find.text('Mobile number'), findsOneWidget);

      // Invalid number is rejected in place.
      await tester.enterText(find.byType(TextField), '12345');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(find.text('Code sent to +91 98765 43210'), findsOneWidget);

      // The demo backend rejects 000000.
      await tester.enterText(find.byType(TextField), '000000');
      await settle(tester);
      expect(find.textContaining('not correct'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await settle(tester, 20);

      // Parent lands on "Who's learning today?" with the demo children.
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('Anya'), findsOneWidget);
      expect(find.text('Parent dashboard'), findsOneWidget);

      await tester.tap(find.text('Aarav'));
      await settle(tester);
      for (final digit in ['1', '3', '5', '7']) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await settle(tester, 20);

      // Child home with the bottom navigation.
      expect(find.text('Aarav'), findsWidgets);
      expect(find.text('Practice'), findsWidgets);
      await tester.tap(find.text('Learn').last);
      await settle(tester);
      expect(find.text('Learn'), findsWidgets);
      await tester.tap(find.text('Progress').last);
      await settle(tester);
      expect(find.text('Progress'), findsWidgets);
    },
  );

  testWidgets(
    '"Change" on the code screen lets the parent enter another number',
    (tester) async {
      await bootMock(tester);
      await tester.tap(find.text('Skip'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(find.text('Code sent to +91 98765 43210'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await settle(tester);
      expect(find.text('Mobile number'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '9123456789');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(find.text('Code sent to +91 91234 56789'), findsOneWidget);
    },
  );

  testWidgets(
    'demo mode: parent opens the parent app from the profile chooser',
    (tester) async {
      await bootMock(tester);
      await tester.tap(find.text('Skip'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '123456');
      await settle(tester, 20);

      await tester.tap(find.text('Parent dashboard'));
      await settle(tester, 20);
      expect(find.text('Reports'), findsWidgets);
      expect(find.text('Alerts'), findsWidgets);
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      expect(find.text('Settings'), findsWidgets);
    },
  );

  testWidgets('real API mode: OTP sign-in against the backend contract', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await loadAppFonts();
    SharedPreferences.setMockInitialValues({'sp_intro_seen': true});
    final adapter = FakeHttpAdapter({
      'POST /auth/otp/request': (_) => (status: 204, body: null),
      'POST /auth/otp/verify': (options) =>
          (options.data as Map)['otp'] == '123456'
          ? (
              status: 200,
              body: {
                'accessToken': 'tok',
                'parent': {'id': 'p1'},
              },
            )
          : (
              status: 401,
              body: {
                'code': 'INVALID_OTP',
                'message': 'That code is not correct.',
              },
            ),
      'GET /students': (_) => (status: 200, body: {'items': <Object>[]}),
    });
    await configureDependencies(
      prefs: await SharedPreferences.getInstance(),
      secureStore: MemorySecureStore(),
      baseUrl: 'http://test/api/v1',
      dio: Dio()..httpClientAdapter = adapter,
      useMockData: false,
    );
    await tester.pumpWidget(const SahajpathApp(splashDuration: Duration.zero));
    await settle(tester);

    expect(find.text('Mobile number'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '000000');
    await settle(tester);
    expect(find.text('That code is not correct.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester, 20);
    // No children yet: the chooser offers only "Add child".
    expect(find.text('Add child'), findsOneWidget);
  });

  Future<void> signInAsParent(WidgetTester tester) async {
    await tester.tap(find.text('Skip'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester, 20);
  }

  Future<void> openChildWithPin(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await settle(tester);
    for (final digit in ['1', '3', '5', '7']) {
      await tester.tap(find.text(digit).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester, 20);
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  testWidgets('switch profile returns to the chooser without a new SMS code', (
    tester,
  ) async {
    await bootMock(tester);
    await signInAsParent(tester);
    await openChildWithPin(tester, 'Aarav');
    expect(find.text('Practice'), findsWidgets);

    // Avatar → Switch profile.
    await tester.tap(find.byType(AvatarImage).first);
    await settle(tester);
    await tester.tap(find.text('Switch profile'));
    await settle(tester, 20);

    // Parent is still signed in: chooser, not the phone screen.
    expect(find.text('Parent dashboard'), findsOneWidget);
    expect(find.text('Mobile number'), findsNothing);

    // The other child can now sign in with their own PIN.
    await openChildWithPin(tester, 'Anya');
    expect(find.text('Practice'), findsWidgets);
  });

  testWidgets('Back on any tab returns to Home before leaving the app', (
    tester,
  ) async {
    await bootMock(tester);
    await signInAsParent(tester);
    await openChildWithPin(tester, 'Aarav');

    await tester.tap(find.text('Progress').last);
    await settle(tester);
    await pressBack(tester);
    expect(find.textContaining('Good '), findsOneWidget); // Home greeting

    await tester.tap(find.text('Learn').last);
    await settle(tester);
    await pressBack(tester);
    expect(find.textContaining('Good '), findsOneWidget);
  });

  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));
  String locationOf(WidgetTester tester) => routerOf(tester).state.uri.path;

  testWidgets(
    'Back from a lesson walks back through the screens that opened it',
    (tester) async {
      await bootMock(tester);
      await signInAsParent(tester);
      await openChildWithPin(tester, 'Aarav');

      await tester.tap(find.text('Learn').last);
      await settle(tester);
      routerOf(tester).push(Routes.subject('science'));
      await settle(tester);
      routerOf(tester).push(Routes.chapter('science', 'science-ch4'));
      await settle(tester);
      routerOf(tester).push(Routes.lesson('sci-4-1'));
      await settle(tester, 20);
      expect(locationOf(tester), '/lesson/sci-4-1');

      for (final expected in [
        '/learn/subject/science/chapter/science-ch4',
        '/learn/subject/science',
        Routes.learn,
        Routes.home, // tab root: the app-wide fallback takes over
      ]) {
        await pressBack(tester);
        expect(locationOf(tester), expected);
      }
    },
  );

  testWidgets(
    'parent app: Back from pushed pages returns to the previous page',
    (tester) async {
      await bootMock(tester);
      await signInAsParent(tester);
      await tester.tap(find.text('Parent dashboard'));
      await settle(tester, 20);
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      routerOf(tester).push(Routes.privacy);
      await settle(tester);
      expect(locationOf(tester), Routes.privacy);

      await pressBack(tester);
      expect(locationOf(tester), Routes.parentSettings);
      await pressBack(tester);
      expect(locationOf(tester), Routes.parentHome);
    },
  );

  // Android 14+ predictive back: if Flutter reports "not handled", Android closes the app without
  // asking Flutter, so handlePopRoute() alone cannot catch this regression.
  testWidgets('Flutter claims Back on tabs and only releases it on Home', (
    tester,
  ) async {
    bool? frameworkHandlesBack;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          frameworkHandlesBack = call.arguments as bool;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    // Real devices report lifecycle; WidgetsApp only talks to Android once it is known.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await bootMock(tester);
    await signInAsParent(tester);
    await openChildWithPin(tester, 'Aarav');
    expect(frameworkHandlesBack, isFalse, reason: 'Home: Back exits the app');

    await tester.tap(find.text('Learn').last);
    await settle(tester);
    expect(frameworkHandlesBack, isTrue, reason: 'Learn tab: Back goes Home');

    await pressBack(tester);
    expect(find.textContaining('Good '), findsOneWidget);
    expect(frameworkHandlesBack, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('parent app: Back goes to parent home, then to the chooser', (
    tester,
  ) async {
    await bootMock(tester);
    await signInAsParent(tester);
    await tester.tap(find.text('Parent dashboard'));
    await settle(tester, 20);
    await tester.tap(find.text('Settings').last);
    await settle(tester);
    await pressBack(tester);
    expect(find.textContaining('Namaste'), findsOneWidget);
    await pressBack(tester);
    expect(find.text('Parent dashboard'), findsOneWidget);
  });

  testWidgets(
    'sign out from the profile chooser asks first, then shows sign-in',
    (tester) async {
      await bootMock(tester);
      await signInAsParent(tester);
      await tester.tap(find.byTooltip('Sign out'));
      await settle(tester);
      expect(find.text('Sign out of SahajPath?'), findsOneWidget);
      await tester.tap(find.text('Sign out').last);
      await settle(tester, 20);
      expect(find.text('Mobile number'), findsOneWidget);
    },
  );

  testWidgets('splash shows the logo for its minimum time', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    await configureDependencies(
      prefs: await SharedPreferences.getInstance(),
      secureStore: MemorySecureStore(),
      useMockData: true,
    );
    await tester.pumpWidget(const SahajpathApp());
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1000));
    await settle(tester);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets(
    'child app opens the parent dashboard after the grown-ups check',
    (tester) async {
      await bootMock(tester);
      await signInAsParent(tester);
      await openChildWithPin(tester, 'Aarav');

      await tester.tap(find.byTooltip('Parent dashboard'));
      await settle(tester);
      expect(find.text('Grown-ups only'), findsOneWidget);

      // A wrong answer keeps the child out.
      await tester.tap(find.text('1').last);
      await tester.tap(find.text('1').last);
      await settle(tester);
      expect(find.text('Not quite — try this one.'), findsOneWidget);

      // Solve the (random) question shown.
      final question = tester.widget<Text>(find.textContaining(' × ')).data!;
      final numbers = RegExp(r'(\d+) × (\d+)').firstMatch(question)!;
      final answer =
          int.parse(numbers.group(1)!) * int.parse(numbers.group(2)!);
      for (final digit in answer.toString().split('')) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await settle(tester, 20);
      expect(find.textContaining('Namaste'), findsOneWidget);
    },
  );

  testWidgets(
    'child "Edit profile" goes through the grown-ups check to the parent edit form',
    (tester) async {
      await bootMock(tester);
      await signInAsParent(tester);
      await openChildWithPin(tester, 'Aarav');

      // Home avatar → account sheet → My profile → Edit.
      await tester.tap(find.byType(AvatarImage).first);
      await settle(tester);
      await tester.tap(find.text('My profile').last);
      await settle(tester, 20);
      await tester.tap(find.byKey(const ValueKey('my-profile-edit')));
      await settle(tester);

      // PATCH /students/:id is parent-only: the child must pass the gate first.
      expect(find.text('Grown-ups only'), findsOneWidget);
      expect(
        find.text(
          'Profile changes are made by a parent. Ask a grown-up to answer this.',
        ),
        findsOneWidget,
      );
      final question = tester.widget<Text>(find.textContaining(' × ')).data!;
      final numbers = RegExp(r'(\d+) × (\d+)').firstMatch(question)!;
      final answer =
          int.parse(numbers.group(1)!) * int.parse(numbers.group(2)!);
      for (final digit in answer.toString().split('')) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await settle(tester, 20);

      // Now on the parent session, in the edit form for Aarav.
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Aarav'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
    },
  );
}
