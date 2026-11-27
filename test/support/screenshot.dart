import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Design-review screenshots: renders a screen at the design's 360×780 dp phone size with the
/// real fonts and images, and writes a PNG under `test/screenshots/goldens/`.
///
///   flutter test test/screenshots --update-goldens
///
/// Compare the PNGs with the reference frames of the approved design. Emoji render as boxes in
/// tests (no emoji font); that is expected.
const designSize = Size(360, 780);

var _fontsLoaded = false;

Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      loader.addFont(
        Future.value(
          ByteData.sublistView(File(file).readAsBytesSync()),
        ),
      );
    }
    await loader.load();
  }

  await family(AppText.fontFamily, [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
      'assets/fonts/PlusJakartaSans-$w.ttf',
  ]);
  await family(AppText.chalkFamily, [
    'assets/fonts/Kalam-Regular.ttf',
    'assets/fonts/Kalam-Bold.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final icons = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    if (icons.existsSync()) await family('MaterialIcons', [icons.path]);
  }
}

/// Pumps [page] inside the app theme (and optional [providers]) and saves a screenshot.
/// [routes] lets a page that calls `context.go/push` render inside a router.
Future<void> shoot(
  WidgetTester tester,
  String name,
  Widget page, {
  List<BlocProvider> providers = const [],
  Size size = designSize,
}) async {
  await loadAppFonts();
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      // Any navigation from the page under test lands on a blank route.
      GoRoute(path: '/:rest(.*)', builder: (_, _) => const SizedBox()),
    ],
  );
  Widget app = MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    routerConfig: router,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
  );
  if (providers.isNotEmpty) {
    app = MultiBlocProvider(providers: providers, child: app);
  }

  await tester.runAsync(() async {
    await tester.pumpWidget(app);
    // Decode every asset image so it appears in the screenshot.
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
  await expectLater(
    find.byWidgetPredicate((w) => w is MaterialApp || w is MultiBlocProvider).first,
    matchesGoldenFile('goldens/$name.png'),
  );
}

/// Every registered asset must exist on disk.
void expectAssetsExist() {
  for (final path in AppAssets.all) {
    expect(File(path).existsSync(), isTrue, reason: 'missing asset $path');
  }
}

/// Session + active child providers for screens that read the current child (demo: Aarav).
List<BlocProvider> demoSessionProviders() {
  final repo = MockAuthRepository(MockStudentRepository());
  final session = SessionCubit(
    restoreSession: RestoreSession(repo),
    signOut: SignOut(repo),
  );
  final active = ActiveStudentCubit(session)..select(DemoStudents.aarav);
  return [
    BlocProvider<SessionCubit>.value(value: session),
    BlocProvider<ActiveStudentCubit>.value(value: active),
  ];
}
