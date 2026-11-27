import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/child_profile_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/delete_account_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/parent_settings_page.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/pages/privacy_page.dart';

/// Parent app → Settings tab root.
RouteBase parentSettingsTabRoute() => GoRoute(
  path: Routes.parentSettings,
  builder: (_, _) => BlocProvider(
    create: (_) => sl<ParentSettingsCubit>()..load(),
    child: const ParentSettingsPage(),
  ),
);

/// Full-screen settings routes (no bottom navigation).
List<RouteBase> parentSettingsRoutes() => [
  GoRoute(
    path: Routes.childProfilePattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          sl<ChildProfileCubit>(param1: state.pathParameters['studentId']!)
            ..load(),
      child: const ChildProfilePage(),
    ),
  ),
  GoRoute(
    path: Routes.privacy,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<PrivacyCubit>()..load(),
      child: const PrivacyPage(),
    ),
  ),
  GoRoute(
    path: Routes.deleteAccount,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<DeleteAccountCubit>()..load(),
      child: const DeleteAccountPage(),
    ),
  ),
];
