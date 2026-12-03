import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Account actions shared by every screen that offers "Switch profile", "Parent dashboard" or
/// "Sign out". The sheets follow the app's sheet design (icon tile, headline, primary button,
/// text link) rather than platform dialogs.
abstract final class AccountActions {
  static const switchProfile = 'Switch profile';
  static const parentDashboard = 'Parent dashboard';
  static const signOut = 'Sign out';
  static const logOut = 'Log out';
  static const signOutTitle = 'Sign out of SahajPath?';
  static const signOutBody =
      'Everyone on this phone will be signed out. You’ll need the parent’s mobile number and an SMS code to sign in again.';
  static const cancel = 'Cancel';
  static const gateTitle = 'Grown-ups only';
  static const gateBody =
      'The parent dashboard is for parents. Ask a grown-up to answer this.';
  static String gateQuestion(int a, int b) => 'What is $a × $b?';
  static const gateWrong = 'Not quite — try this one.';
  static const gateOpen = 'Open parent dashboard';

  /// Back to "Who's learning today?". A child's PIN session ends without signing the parent
  /// out; on a parent session the chosen child is simply cleared. The router redirect then
  /// shows the profile chooser.
  static Future<void> switchToProfiles(BuildContext context) async {
    final session = context.read<SessionCubit>();
    final active = context.read<ActiveStudentCubit>();
    final router = GoRouter.of(context);
    if (session.state.session?.isParent ?? false) {
      active.clear();
      router.go(Routes.profiles);
    } else {
      await session.switchProfile();
    }
  }

  /// From the child app to the parent dashboard, behind a grown-ups check so a child cannot
  /// open parent settings on their own. On a child's PIN session the parent session (kept on
  /// this device) becomes current again.
  ///
  /// This is a parental gate, not authentication; a parent PIN is the proper control and is an
  /// open product decision (docs/progress/current-task.md).
  static Future<void> openParentDashboard(BuildContext context) =>
      _asParent(context, Routes.parentHome, body: gateBody);

  /// "Edit" on the child's own profile. Editing a profile (`PATCH /students/:id`) is
  /// parent-only, so:
  /// - on a parent session the edit form opens straight away (parent token);
  /// - on a child's PIN session a grown-up passes the gate, the parent session kept on this
  ///   device becomes current again, and the parent's edit form for this child opens.
  ///
  /// Returns true when the form was opened in place and saved (the caller reloads).
  static Future<bool> editChildProfile(
    BuildContext context,
    String studentId,
  ) async {
    final session = context.read<SessionCubit>();
    if (session.state.session?.isParent ?? false) {
      final saved = await GoRouter.of(context).push<bool>(Routes.editMyProfile);
      return saved ?? false;
    }
    await _asParent(
      context,
      Routes.childProfileEdit(studentId),
      body: gateEditBody,
    );
    return false;
  }

  static const gateEditBody =
      'Profile changes are made by a parent. Ask a grown-up to answer this.';

  /// Grown-ups check, then switch to the parent session (if on a child's PIN session) and go
  /// to [destination]. Without a parent session on this device, switchProfile signs out.
  static Future<void> _asParent(
    BuildContext context,
    String destination, {
    required String body,
  }) async {
    final session = context.read<SessionCubit>();
    final router = GoRouter.of(context);
    final passed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ParentGateSheet(body: body),
    );
    if (!(passed ?? false)) return;
    if (!(session.state.session?.isParent ?? false)) {
      await session.switchProfile();
      // No parent session on this device: switchProfile signed out instead.
      if (!(session.state.session?.isParent ?? false)) return;
    }
    router.go(destination);
  }

  /// Asks for confirmation in the app's sheet style, then signs everyone out (the router
  /// returns to sign-in).
  static Future<void> confirmSignOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => const _ConfirmSheet(
        icon: Icons.logout_rounded,
        color: AppColors.danger,
        title: signOutTitle,
        body: signOutBody,
        confirmLabel: signOut,
      ),
    );
    if (confirmed ?? false) await session.signOut();
  }
}

/// Design-system confirmation sheet: tinted icon tile, headline, body, full-width coloured
/// action and a "Cancel" link.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.confirmLabel,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon: icon, color: color, size: 52),
            Gap.md,
            Text(title, style: AppText.titleLarge),
            Gap.xs,
            Text(body, style: AppText.bodySmall),
            Gap.xl,
            PrimaryButton(
              label: confirmLabel,
              color: color,
              trailingArrow: false,
              onPressed: () => Navigator.pop(context, true),
            ),
            Gap.xs,
            Center(
              child: LinkButton(
                label: AccountActions.cancel,
                color: AppColors.inkSoft,
                onPressed: () => Navigator.pop(context, false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Grown-ups only" check: a two-digit multiplication answered on the app's number pad.
class _ParentGateSheet extends StatefulWidget {
  const _ParentGateSheet({required this.body});

  final String body;

  @override
  State<_ParentGateSheet> createState() => _ParentGateSheetState();
}

class _ParentGateSheetState extends State<_ParentGateSheet> {
  final _random = Random();
  late int _a;
  late int _b;
  var _answer = '';
  var _wrong = false;

  @override
  void initState() {
    super.initState();
    _newQuestion();
  }

  void _newQuestion() {
    _a = 6 + _random.nextInt(4); // 6..9
    _b = 6 + _random.nextInt(4);
    _answer = '';
  }

  void _digit(String d) {
    if (_answer.length >= 2) return;
    setState(() {
      _wrong = false;
      _answer += d;
    });
    if (_answer.length == 2) {
      if (int.parse(_answer) == _a * _b) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _wrong = true;
          _newQuestion();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(
              icon: Icons.family_restroom_rounded,
              color: AppColors.primary,
              size: 52,
            ),
            Gap.md,
            Text(AccountActions.gateTitle, style: AppText.titleLarge),
            Gap.xs,
            Text(widget.body, style: AppText.bodySmall),
            Gap.lg,
            Row(
              children: [
                Expanded(
                  child: Text(
                    AccountActions.gateQuestion(_a, _b),
                    style: AppText.title,
                  ),
                ),
                Container(
                  width: 88,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: _wrong ? AppColors.danger : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Text(_answer, style: AppText.headline),
                ),
              ],
            ),
            SizedBox(
              height: 22,
              child: _wrong
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        AccountActions.gateWrong,
                        style: AppText.caption.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    )
                  : null,
            ),
            Gap.xs,
            NumberPad(
              onDigit: _digit,
              onBackspace: () => setState(() {
                if (_answer.isNotEmpty) {
                  _answer = _answer.substring(0, _answer.length - 1);
                }
              }),
            ),
          ],
        ),
      ),
    );
  }
}
