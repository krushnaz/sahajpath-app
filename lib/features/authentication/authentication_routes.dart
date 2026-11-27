import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/pages/login_page.dart';
import 'package:sahajpath_app/features/authentication/presentation/pages/verify_otp_page.dart';

/// Phone and code screens share one [OtpLoginCubit] through a [ShellRoute].
List<RouteBase> authRoutes() => [
  ShellRoute(
    builder: (_, _, child) =>
        BlocProvider(create: (_) => sl<OtpLoginCubit>(), child: child),
    routes: [
      GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
      GoRoute(path: Routes.verifyOtp, builder: (_, _) => const VerifyOtpPage()),
    ],
  ),
];
