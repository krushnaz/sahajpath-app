@Tags(['screenshot'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';

import '../support/screenshot.dart';

/// Opens a sheet as soon as the host page is shown.
class _SheetHost extends StatefulWidget {
  const _SheetHost(this.open);

  final Future<void> Function(BuildContext) open;

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

void main() {
  testWidgets(
    'sign-out sheet',
    (t) => shoot(
      t,
      'account_sign_out_sheet',
      _SheetHost(AccountActions.confirmSignOut),
      providers: demoSessionProviders(),
    ),
  );
  testWidgets(
    'switch-to-parent confirmation sheet',
    (t) => shoot(
      t,
      'account_parent_gate_sheet',
      _SheetHost(AccountActions.openParentDashboard),
      providers: demoSessionProviders(),
    ),
  );
}
