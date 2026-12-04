import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/board_strings.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/student_account_strings.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/badge_tile.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/child_avatar.dart';

/// The child's own profile ("A profile kids are proud of").
class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<AccountProfileCubit, AccountProfile>(
        skeleton: SkeletonLayout.profile,
        builder: (context, profile) => _ProfileBody(profile: profile),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile});

  final AccountProfile profile;

  void _notReady(BuildContext context) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text(StudentAccountStrings.settingNotReady)),
    );

  /// Opens the edit form (name, school, board and class, medium, interests). Editing is
  /// parent-only: a child's PIN session goes through the grown-ups check and the parent
  /// session first (see [AccountActions.editChildProfile]). Reloads after an in-place save.
  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<AccountProfileCubit>();
    final saved = await AccountActions.editChildProfile(
      context,
      cubit.studentId,
    );
    if (saved && context.mounted) cubit.load();
  }

  /// A parent-held device goes back to the chooser; a child's own PIN session signs out so the
  /// next person signs in (the parent area always needs the parent).
  /// "Switch profile" returns to the profile chooser without signing the parent out.
  /// "Parent area" opens the parent app on a parent session; from a child's PIN session it goes
  /// to the chooser first, so the child cannot open the parent app on their own.
  /// "Switch profile" returns to the profile chooser without signing the parent out;
  /// "Parent area" opens the parent dashboard after a grown-ups check.
  void _switchProfile(BuildContext context, {required bool parentArea}) {
    if (parentArea) {
      AccountActions.openParentDashboard(context);
    } else {
      AccountActions.switchToProfiles(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AccountProfileCubit>();
    final topInset = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            child: Stack(
              children: [
                Container(
                  height: topInset + 268,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppRadius.sheet),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    topInset + AppSpacing.xs,
                    AppSpacing.page,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Space for the pinned back / edit row drawn above the scroll view.
                      const SizedBox(height: 44),
                      Transform.translate(
                        offset: const Offset(0, -18),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: ChildAvatar(
                                studentId: cubit.studentId,
                                name: profile.fullName,
                                gender: context
                                    .read<ActiveStudentCubit>()
                                    .state
                                    ?.gender,
                                size: 72,
                              ),
                            ),
                            Gap.xs,
                            Text(
                              profile.fullName,
                              style: AppText.headline,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile.classLine,
                              style: AppText.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: StatTile(
                                icon: Icons.bolt_rounded,
                                iconColor: AppColors.warning,
                                value: StudentAccountStrings.days(
                                  profile.streakDays,
                                ),
                                label: StudentAccountStrings.streak,
                              ),
                            ),
                            Gap.xs,
                            Expanded(
                              child: StatTile(
                                icon: Icons.watch_later_rounded,
                                value: StudentAccountStrings.hours(
                                  profile.hoursThisMonth,
                                ),
                                label: StudentAccountStrings.thisMonth,
                              ),
                            ),
                            if (profile.mastered case final mastered?) ...[
                              Gap.xs,
                              Expanded(
                                child: StatTile(
                                  icon: Icons.workspace_premium_rounded,
                                  iconColor: AppColors.success,
                                  value: '$mastered',
                                  label: StudentAccountStrings.mastered,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Gap.xl,
                      // No badge row when there are no badges (real mode: not in the PRD).
                      if (profile.badges.isNotEmpty) ...[
                        SectionHeader(
                          title: StudentAccountStrings.achievements,
                          actionLabel: StudentAccountStrings.seeAll,
                          onAction: () => context.push(Routes.achievements),
                        ),
                        Gap.sm,
                        BadgeGrid(
                          badges: profile.badges,
                          onTap: (_) => context.push(Routes.achievements),
                        ),
                        Gap.lg,
                      ],
                      SectionHeader(
                        title: StudentAccountStrings.myInterests,
                        actionLabel: StudentAccountStrings.edit,
                        onAction: () async {
                          await context.push(Routes.myInterests);
                          if (context.mounted) cubit.load();
                        },
                      ),
                      Gap.sm,
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final i in profile.interests)
                            SelectChip(
                              label: i.label,
                              emoji: i.emoji,
                              selected: true,
                              dense: true,
                              onTap: () => context.push(Routes.myInterests),
                            ),
                        ],
                      ),
                      Gap.md,
                      SettingsGroup(
                        children: [
                          SettingsRow(
                            key: const ValueKey('my-profile-boards'),
                            icon: Icons.draw_outlined,
                            title: BoardStrings.myBoards,
                            subtitle: BoardStrings.myBoardsSub,
                            onTap: () => context.push(Routes.myBoards),
                          ),
                          SettingsRow(
                            icon: Icons.translate_rounded,
                            title: StudentAccountStrings.tutorLanguage,
                            value: profile.tutorLanguage,
                            onTap: () => _edit(context),
                          ),
                          SettingsRow(
                            icon: Icons.timer_outlined,
                            title: StudentAccountStrings.dailyGoal,
                            value: profile.dailyGoal,
                            onTap: () => _notReady(context),
                          ),
                          SettingsRow(
                            icon: Icons.record_voice_over_outlined,
                            title: StudentAccountStrings.tutorVoice,
                            subtitle: StudentAccountStrings.tutorVoiceSub,
                            trailing: Switch(
                              value: profile.tutorVoice,
                              onChanged: cubit.setTutorVoice,
                            ),
                          ),
                          SettingsRow(
                            icon: Icons.switch_account_outlined,
                            title: StudentAccountStrings.switchProfile,
                            subtitle: StudentAccountStrings.switchProfileSub(
                              profile.otherChildren,
                            ),
                            onTap: () =>
                                _switchProfile(context, parentArea: false),
                          ),
                          SettingsRow(
                            icon: Icons.lock_outline_rounded,
                            title: StudentAccountStrings.parentArea,
                            subtitle: StudentAccountStrings.parentAreaSub,
                            onTap: () =>
                                _switchProfile(context, parentArea: true),
                          ),
                          SettingsRow(
                            icon: Icons.logout_rounded,
                            title: AccountActions.logOut,
                            titleColor: AppColors.danger,
                            onTap: () => AccountActions.confirmSignOut(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Pinned: stays at the top while the profile scrolls.
        Positioned(
          left: AppSpacing.page,
          right: AppSpacing.page,
          top: topInset + AppSpacing.xs,
          child: Row(
            children: [
              const AppBackButton(),
              const Spacer(),
              CircleIconButton(
                key: const ValueKey('my-profile-edit'),
                icon: Icons.edit_outlined,
                tooltip: StudentAccountStrings.edit,
                onPressed: () => _edit(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
