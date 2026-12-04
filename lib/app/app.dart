import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/break_reminder/break_reminder_host.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/app_router.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';
import 'package:sahajpath_app/features/notifications/push/push_tap_handler.dart';
import 'package:sahajpath_app/features/onboarding/presentation/bloc/intro_cubit.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';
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

  /// Opens tapped pushes (Full Step 5); null when push is off (mock mode, tests, no Firebase).
  PushTapHandler? _pushTaps;

  @override
  void initState() {
    super.initState();
    _session.start(minimumDuration: widget.splashDuration);
    if (sl.isRegistered<PushMessaging>()) {
      _pushTaps = PushTapHandler(
        messaging: sl<PushMessaging>(),
        session: _session,
        inbox: sl.isRegistered<NotificationInboxRepository>()
            ? sl<NotificationInboxRepository>()
            : null,
        refresh: sl.isRegistered<InboxRefreshSignal>()
            ? sl<InboxRefreshSignal>()
            : null,
        navigate: (target) => target.push
            ? unawaited(_router.push<void>(target.location))
            : _router.go(target.location),
      );
      unawaited(_pushTaps!.start());
    }
  }

  /// Break interval from today's plan (`breakAfterMinutes`). Mock mode keeps the 25-minute
  /// default.
  Future<int?> Function()? get _loadBreakInterval => AppConfig.useMockData
      ? null
      : () async =>
            (await sl<ProgressRepository>().todayPlan()).breakAfterMinutes;

  @override
  void dispose() {
    unawaited(_pushTaps?.dispose());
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
            child: BreakReminderHost(
              router: _router,
              loadIntervalMinutes: _loadBreakInterval,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
