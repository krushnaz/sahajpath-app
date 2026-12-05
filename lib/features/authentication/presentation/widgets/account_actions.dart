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
  static const gateTitle = 'Switch to the parent account?';
  static const gateBody =
      'The parent dashboard is for parents. Continue only if you are the parent.';
  static const gateOpen = 'Continue';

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

  /// From the child app to the parent dashboard, after a confirmation (owner decision
  /// 5 Dec 2026: no maths question). On a child's PIN session the parent session (kept on
  /// this device) becomes current again.
  ///
  /// This is a confirmation, not authentication; a parent PIN is the proper control and is an
  /// open product decision (docs/progress/current-task.md).
  static Future<void> openParentDashboard(BuildContext context) =>
      _asParent(context, Routes.parentHome, body: gateBody);

  /// "Edit" on the child's own profile. Editing a profile (`PATCH /students/:id`) is
  /// parent-only, so:
  /// - on a parent session the edit form opens straight away (parent token);
  /// - on a child's PIN session the parent confirms, the parent session kept on this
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
      'Profile changes are made by a parent. Continue only if you are the parent.';

  /// Confirmation, then switch to the parent session (if on a child's PIN session) and go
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
      builder: (_) => _ConfirmSheet(
        icon: Icons.family_restroom_rounded,
        color: AppColors.primary,
        title: gateTitle,
        body: body,
        confirmLabel: gateOpen,
      ),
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
