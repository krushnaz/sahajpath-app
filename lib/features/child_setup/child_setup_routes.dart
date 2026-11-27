import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/child_setup_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/consent_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/set_pin_page.dart';
import 'package:sahajpath_app/features/child_setup/presentation/pages/setup_done_page.dart';

/// Consent → steps → PIN → all set share one [ChildSetupCubit] through a [ShellRoute].
List<RouteBase> childSetupRoutes() => [
  ShellRoute(
    builder: (_, _, child) => MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ChildSetupCubit>()),
        BlocProvider(create: (_) => sl<SetupOptionsCubit>()..load()),
      ],
      child: child,
    ),
    routes: [
      GoRoute(path: Routes.consent, builder: (_, _) => const ConsentPage()),
      GoRoute(
        path: Routes.childSetup,
        builder: (_, _) => const ChildSetupPage(),
      ),
      GoRoute(path: Routes.setPin, builder: (_, _) => const SetPinRoute()),
      GoRoute(path: Routes.setupDone, builder: (_, _) => const SetupDonePage()),
    ],
  ),
];
