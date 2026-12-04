import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/delete_child_dialog.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/reset_pin_sheet.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';

/// Parent view of one child: details, learning settings and PIN security.
class ChildProfilePage extends StatelessWidget {
  const ChildProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<ChildProfileCubit, ChildProfileView>(
        skeleton: SkeletonLayout.profile,
        // Back/edit bar is pinned; the profile hero and sections scroll under it.
        builder: (context, view) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopBar(view: view),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(view: view),
                    Padding(
                      padding: AppSpacing.pagePadding,
                      child: _Sections(view: view),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned top bar: back and edit, on the header tint (extends behind the status bar).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.view});

  final ChildProfileView view;

  @override
  Widget build(BuildContext context) {
    final student = view.student;
    return ColoredBox(
      color: AppColors.headerSky,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              const AppBackButton(),
              const Spacer(),
              CircleIconButton(
                key: const ValueKey('child-profile-edit'),
                icon: Icons.edit_outlined,
                tooltip: ParentSettingsStrings.editProfile,
                onPressed: () async {
                  final cubit = context.read<ChildProfileCubit>();
                  final saved = await context.push<bool>(
                    Routes.childProfileEdit(student.id),
                  );
                  if ((saved ?? false) && context.mounted) cubit.load();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.view});

  final ChildProfileView view;

  @override
  Widget build(BuildContext context) {
    final student = view.student;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.headerSky,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          children: [
            // Sits just under the pinned back/edit bar (no upward offset: it would be clipped).
            ChildAvatar(student: student, size: 80),
            Gap.xs,
            Semantics(
              header: true,
              child: Text(
                student.name,
                style: AppText.headline.copyWith(fontSize: 24),
              ),
            ),
            Gap.xxs,
            Text(
              ParentSettingsStrings.headerLine(
                student.grade,
                student.board,
                view.details.joinedOn,
              ),
              style: AppText.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.view});

  final ChildProfileView view;

  @override
  Widget build(BuildContext context) {
    final student = view.student;
    final details = view.details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Gap.xs,
        const SettingsSectionLabel(ParentSettingsStrings.details),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.person_outline_rounded,
              title: ParentSettingsStrings.name,
              value: details.fullName.isEmpty ? student.name : details.fullName,
              onTap: () => _edit(context),
            ),
            SettingsRow(
              icon: Icons.assignment_outlined,
              title: ParentSettingsStrings.classLabel,
              value: ParentSettingsStrings.classValue(student.grade),
              onTap: () => _edit(context),
            ),
            SettingsRow(
              icon: Icons.description_outlined,
              title: ParentSettingsStrings.boardMedium,
              value:
                  '${student.board} · '
                  '${ParentSettingsStrings.medium(student.language)}',
              onTap: () => _edit(context),
            ),
          ],
        ),
        const SettingsSectionLabel(ParentSettingsStrings.learning),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.timer_outlined,
              title: ParentSettingsStrings.dailyGoal,
              value: ParentSettingsStrings.goalValue(details),
              onTap: () => _edit(context),
            ),
            SettingsRow(
              icon: Icons.favorite_border_rounded,
              title: ParentSettingsStrings.interestsSubjects,
              subtitle: student.interests.isEmpty
                  ? null
                  : student.interests.join(', '),
              onTap: () => _edit(context),
            ),
            SettingsRow(
              icon: Icons.bar_chart_rounded,
              title: ParentSettingsStrings.retakeCheck,
              subtitle: ParentSettingsStrings.retakeCheckBody,
              onTap: () => showComingNext(context),
            ),
          ],
        ),
        // Step 9: parent-only; the plan page loads prices and hides buying when the server
        // has payments off ("Upgrades are not available yet").
        const SettingsSectionLabel(PaymentsStrings.planSection),
        SettingsGroup(
          children: [
            SettingsRow(
              key: const ValueKey('child-plan'),
              icon: Icons.workspace_premium_outlined,
              title: PaymentsStrings.upgradeRenew,
              subtitle: PaymentsStrings.upgradeRenewBody,
              onTap: () => context.push(
                Routes.childPlan(student.id, name: student.name),
              ),
            ),
          ],
        ),
        const SettingsSectionLabel(ParentSettingsStrings.security),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.key_outlined,
              title: ParentSettingsStrings.resetPin(student.name),
              subtitle: ParentSettingsStrings.resetPinBody(student.name),
              onTap: () => _resetPin(context),
            ),
            // Enforced by the backend for every child (ACC-04/07); shown, not editable.
            const SettingsRow(
              icon: Icons.lock_clock_outlined,
              title: ParentSettingsStrings.lockRule,
              subtitle: ParentSettingsStrings.lockRuleBody,
            ),
          ],
        ),
        const SettingsSectionLabel(
          ParentSettingsStrings.dangerZone,
          color: AppColors.danger,
        ),
        if (view.deletion case final deletion?)
          DeletionNotice(
            key: const ValueKey('child-deletion-notice'),
            title: ParentSettingsStrings.childDeletionScheduled(deletion.dueAt),
            body: ParentSettingsStrings.cancelChildDeletionBody(student.name),
            onCancel: () => _cancelDeletion(context),
          )
        else
          SettingsGroup(
            children: [
              SettingsRow(
                key: const ValueKey('delete-child-data'),
                icon: Icons.delete_outline_rounded,
                title: ParentSettingsStrings.deleteChildData,
                titleColor: AppColors.danger,
                subtitle: ParentSettingsStrings.deleteChildDataBody(
                  student.name,
                ),
                onTap: () => _requestDeletion(context),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _requestDeletion(BuildContext context) async {
    final cubit = context.read<ChildProfileCubit>();
    if (!await confirmDeleteChild(context, view.student.name)) return;
    final failure = await cubit.requestDeletion();
    if (!context.mounted) return;
    final due = cubit.state.data?.deletion?.dueAt;
    showSettingsMessage(
      context,
      failure != null
          ? preferencesFailureMessage(failure)
          : (due == null
                ? ParentSettingsStrings.saved
                : ParentSettingsStrings.childDeletionScheduledMessage(
                    view.student.name,
                    due,
                  )),
    );
  }

  Future<void> _cancelDeletion(BuildContext context) async {
    final cubit = context.read<ChildProfileCubit>();
    final ok = await confirmCancelDeletion(
      context,
      ParentSettingsStrings.cancelChildDeletionBody(view.student.name),
    );
    if (!ok) return;
    final failure = await cubit.cancelDeletion();
    if (!context.mounted) return;
    showSettingsMessage(
      context,
      failure != null
          ? preferencesFailureMessage(failure)
          : ParentSettingsStrings.deletionCancelled,
    );
  }

  /// Opens the edit form for this child and reloads the profile after a save.
  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<ChildProfileCubit>();
    final saved = await context.push<bool>(
      Routes.childProfileEdit(view.student.id),
    );
    if ((saved ?? false) && context.mounted) cubit.load();
  }

  Future<void> _resetPin(BuildContext context) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => sl<ResetPinCubit>(param1: view.student.id),
        child: ResetPinSheet(childName: view.student.name),
      ),
    );
    if ((saved ?? false) && context.mounted) {
      showSettingsMessage(context, ParentSettingsStrings.pinSaved);
    }
  }
}
