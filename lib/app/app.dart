import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/app_router.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/onboarding/presentation/bloc/intro_cubit.dart';
import 'package:sahajpath_app/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

class SahajpathApp extends StatefulWidget {
  const SahajpathApp({
    super.key,
    this.splashDuration = const Duration(milliseconds: 1500),
  });

  /// Minimum time the splash (logo) screen stays visible on launch.
  final Duration splashDuration;

  @override
  State<SahajpathApp> createState() => _SahajpathAppState();
}

class _SahajpathAppState extends State<SahajpathApp> {
  late final SessionCubit _session = sl<SessionCubit>();
  late final ActiveStudentCubit _activeStudent = sl<ActiveStudentCubit>();
  late final SettingsCubit _settings = sl<SettingsCubit>();
  late final IntroCubit _intro = sl<IntroCubit>();
  late final GoRouter _router = createRouter(_session, _activeStudent, _intro);

  @override
  void initState() {
    super.initState();
    _session.start(minimumDuration: widget.splashDuration);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _session),
        BlocProvider.value(value: _activeStudent),
        BlocProvider.value(value: _settings),
        BlocProvider.value(value: _intro),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => MaterialApp.router(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          debugShowCheckedModeBanner: false,
          // The approved design is light-only; dark mode returns when a dark palette is designed.
          theme: AppTheme.light(),
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          // Default system bar style for every screen (see AppTheme.systemBars). Without it a
          // screen keeps the previous screen's style, e.g. white icons on a white page.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemBars,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
