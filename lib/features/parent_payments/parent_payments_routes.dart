import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/pages/child_plan_page.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/pages/payment_history_page.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_cubits.dart';

/// Parent-only payment screens (under `/parent`, so a child session is redirected away).
List<RouteBase> parentPaymentsRoutes() => [
  GoRoute(
    path: Routes.childPlanPattern,
    builder: (_, state) => BlocProvider(
      create: (_) =>
          sl<ChildPlanCubit>(param1: state.pathParameters['studentId']!)
            ..load(),
      child: ChildPlanPage(childName: state.uri.queryParameters['name'] ?? ''),
    ),
  ),
  GoRoute(
    path: Routes.paymentHistory,
    builder: (_, _) => BlocProvider(
      create: (_) => sl<PaymentHistoryCubit>()..load(),
      child: const PaymentHistoryScreen(),
    ),
  ),
];
