import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/edit_parent_profile_sheet.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';

/// Parent app → Settings tab.
class ParentSettingsPage extends StatelessWidget {
  const ParentSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: LoadStateView<ParentSettingsCubit, ParentSettingsView>(
          skeleton: SkeletonLayout.profile,
          builder: (context, view) => _SettingsList(view: view),
        ),
      ),
    );
  }
}

class _SettingsList extends StatelessWidget {
  const _SettingsList({required this.view});

  final ParentSettingsView view;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ParentSettingsCubit>();
    final settings = view.settings;
    final reports = settings.reports;
    final reportTime = ParentSettingsStrings.clock(
      reports.reportHour,
      reports.reportMinute,
    );
    // The title stays pinned while the settings scroll.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TabTitle(title: ParentSettingsStrings.settingsTitle),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ParentCard(
                      profile: settings.profile,
                      onTap: () => _editProfile(context, settings.profile),
                    ),
                    const SettingsSectionLabel(ParentSettingsStrings.reports),
                    SettingsGroup(
                      children: [
                        SettingsRow(
                          icon: Icons.notifications_none_rounded,
                          title: ParentSettingsStrings.dailyReport,
                          subtitle: ParentSettingsStrings.dailyAt(reportTime),
                          trailing: Switch(
                            value: reports.dailyEnabled,
                            onChanged: (v) =>
                                saveAndReport(context, cubit.setDailyReport(v)),
                          ),
                        ),
                        SettingsRow(
                          icon: Icons.description_outlined,
                          title: ParentSettingsStrings.weeklyReport,
                          subtitle: ParentSettingsStrings.weeklyAt,
                          trailing: Switch(
                            value: reports.weeklyEnabled,
                            onChanged: (v) => saveAndReport(
                              context,
                              cubit.setWeeklyReport(v),
                            ),
                          ),
                        ),
                        SettingsRow(
                          icon: Icons.watch_outlined,
                          title: ParentSettingsStrings.reportTime,
                          value: reportTime,
                          onTap: () => showComingNext(context),
                        ),
                      ],
                    ),
                    const SettingsSectionLabel(
                      ParentSettingsStrings.studySchedule,
                    ),
                    SettingsGroup(
                      children: [
                        SettingsRow(
                          icon: Icons.timer_outlined,
                          title: ParentSettingsStrings.dailyGoal,
                          value: ParentSettingsStrings.hours(
                            settings.schedule.dailyGoalHours,
                          ),
                          onTap: () => showComingNext(context),
                        ),
                        SettingsRow(
                          icon: Icons.calendar_month_outlined,
                          title: ParentSettingsStrings.preferredTime,
                          value: ParentSettingsStrings.timeOfDay(
                            settings.schedule.preferredTime,
                          ),
                          onTap: () => showComingNext(context),
                        ),
                      ],
                    ),
                    if (view.children.isNotEmpty) ...[
                      const SettingsSectionLabel(
                        ParentSettingsStrings.children,
                      ),
                      SettingsGroup(
                        children: [
                          for (final child in view.children)
                            SettingsRow(
                              icon: Icons.person_outline_rounded,
                              title: child.name,
                              subtitle: ParentSettingsStrings.childLine(
                                child.grade,
                              ),
                              onTap: () =>
                                  context.push(Routes.childProfile(child.id)),
                            ),
                        ],
                      ),
                    ],
                    const SettingsSectionLabel(ParentSettingsStrings.account),
                    SettingsGroup(
                      children: [
                        SettingsRow(
                          icon: Icons.shield_outlined,
                          title: ParentSettingsStrings.privacyAndData,
                          subtitle: ParentSettingsStrings.privacyRowSubtitle,
                          onTap: () => context.push(Routes.privacy),
                        ),
                        SettingsRow(
                          icon: Icons.logout_rounded,
                          title: ParentSettingsStrings.signOut,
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
      ],
    );
  }
}

class _ParentCard extends StatelessWidget {
  const _ParentCard({required this.profile, required this.onTap});

  final ParentProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = [
      ParentSettingsStrings.phone(profile.phone),
      profile.email ?? ParentSettingsStrings.noEmail,
      if (profile.language != null)
        ParentSettingsStrings.medium(profile.language!),
    ];
    final meta = [
      if (profile.childrenCount != null)
        ParentSettingsStrings.childrenCount(profile.childrenCount!),
      if (profile.memberSince != null)
        ParentSettingsStrings.memberSince(profile.memberSince!),
    ];
    return AppCard(
      key: const ValueKey('parent-card'),
      color: AppColors.primaryTint,
      borderColor: null,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              profile.initials,
              style: AppText.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name.isEmpty
                      ? ParentSettingsStrings.parent
                      : profile.name,
                  style: AppText.labelSmall,
                ),
                const SizedBox(height: 2),
                for (final line in details)
                  Text(
                    line,
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (meta.isNotEmpty)
                  Text(
                    meta.join(' · '),
                    style: AppText.caption.copyWith(color: AppColors.primary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, size: 20, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}

Future<void> _editProfile(BuildContext context, ParentProfile profile) async {
  final cubit = context.read<ParentSettingsCubit>();
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider(
      create: (_) => sl<SetupOptionsCubit>()..load(),
      child: EditParentProfileSheet(
        profile: profile,
        onSave: cubit.updateProfile,
      ),
    ),
  );
  if ((saved ?? false) && context.mounted) {
    showSettingsMessage(context, ParentSettingsStrings.profileSaved);
  }
}
