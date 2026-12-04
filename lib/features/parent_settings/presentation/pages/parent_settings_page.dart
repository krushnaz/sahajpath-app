import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/edit_parent_profile_sheet.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/report_settings_sheets.dart';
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
                    if (settings.profile.deletionDueAt case final due?) ...[
                      DeletionNotice(
                        key: const ValueKey('account-deletion-banner'),
                        title: ParentSettingsStrings.accountDeletionBanner(due),
                        body: ParentSettingsStrings.accountDeletionBannerBody,
                        onCancel: () => _cancelAccountDeletion(context),
                      ),
                      Gap.md,
                    ],
                    _ParentCard(
                      profile: settings.profile,
                      onTap: () => _editProfile(context, settings.profile),
                    ),
                    const SettingsSectionLabel(ParentSettingsStrings.reports),
                    SettingsGroup(
                      children: [
                        SettingsRow(
                          key: const ValueKey('report-time'),
                          icon: Icons.watch_outlined,
                          title: ParentSettingsStrings.reportTime,
                          subtitle: ParentSettingsStrings.dailyAt(reportTime),
                          value: reportTime,
                          onTap: () => _pickReportTime(context, reports),
                        ),
                        SettingsRow(
                          icon: Icons.description_outlined,
                          title: ParentSettingsStrings.weeklyReportDay,
                          value: ParentSettingsStrings.weeklyOn(
                            reports.weeklyDay,
                          ),
                          onTap: () async {
                            final day = await pickWeekday(
                              context,
                              reports.weeklyDay,
                            );
                            if (day == null || !context.mounted) return;
                            await savePreferencesAndReport(
                              context,
                              cubit.savePreferences(
                                PreferencesUpdate(weeklyDay: day),
                              ),
                            );
                          },
                        ),
                        SettingsRow(
                          icon: Icons.notifications_none_rounded,
                          title: ParentSettingsStrings.pushNotifications,
                          subtitle: ParentSettingsStrings.pushBody,
                          trailing: Switch(
                            value: reports.pushEnabled,
                            onChanged: (v) => savePreferencesAndReport(
                              context,
                              cubit.savePreferences(
                                PreferencesUpdate(pushEnabled: v),
                              ),
                            ),
                          ),
                        ),
                        SettingsRow(
                          icon: Icons.inbox_outlined,
                          title: ParentSettingsStrings.inAppNotifications,
                          subtitle: ParentSettingsStrings.inAppBody,
                          trailing: Switch(
                            value: reports.inAppEnabled,
                            onChanged: (v) => savePreferencesAndReport(
                              context,
                              cubit.savePreferences(
                                PreferencesUpdate(inAppEnabled: v),
                              ),
                            ),
                          ),
                        ),
                        SettingsRow(
                          icon: Icons.bedtime_outlined,
                          title: ParentSettingsStrings.quietHours,
                          subtitle: ParentSettingsStrings.quietBody,
                          value: ParentSettingsStrings.quietValue(
                            reports.quietStartHour,
                            reports.quietEndHour,
                          ),
                          onTap: () async {
                            final hours = await pickQuietHours(
                              context,
                              reports.quietStartHour,
                              reports.quietEndHour,
                            );
                            if (hours == null || !context.mounted) return;
                            await savePreferencesAndReport(
                              context,
                              cubit.savePreferences(
                                PreferencesUpdate(
                                  quietStartHour: hours.$1,
                                  quietEndHour: hours.$2,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    if (settings.schedules.isNotEmpty) ...[
                      const SettingsSectionLabel(
                        ParentSettingsStrings.studySchedule,
                      ),
                      SettingsGroup(
                        children: [
                          for (final schedule in settings.schedules)
                            SettingsRow(
                              key: ValueKey('schedule-${schedule.studentId}'),
                              icon: Icons.timer_outlined,
                              title: schedule.name,
                              subtitle: ParentSettingsStrings.scheduleLine(
                                schedule,
                              ),
                              onTap: () => _editSchedule(context, schedule),
                            ),
                        ],
                      ),
                    ],
                    if (view.children.isNotEmpty) ...[
                      const SettingsSectionLabel(
                        ParentSettingsStrings.children,
                      ),
                      SettingsGroup(
                        children: [
                          for (final child in view.children)
                            if (view.childDeletions[child.id]
                                case final deletion?)
                              SettingsRow(
                                key: ValueKey('child-${child.id}'),
                                icon: Icons.person_outline_rounded,
                                title: child.name,
                                titleColor: AppColors.danger,
                                subtitle:
                                    ParentSettingsStrings.childDeletionScheduled(
                                      deletion.dueAt,
                                    ),
                                trailing: TextButton(
                                  key: ValueKey('cancel-child-${child.id}'),
                                  onPressed: () => _cancelChildDeletion(
                                    context,
                                    child.id,
                                    child.name,
                                  ),
                                  child: const Text(
                                    ParentSettingsStrings.cancel,
                                  ),
                                ),
                                onTap: () => _openChild(context, child.id),
                              )
                            else
                              SettingsRow(
                                key: ValueKey('child-${child.id}'),
                                icon: Icons.person_outline_rounded,
                                title: child.name,
                                subtitle: ParentSettingsStrings.childLine(
                                  child.grade,
                                ),
                                onTap: () => _openChild(context, child.id),
                              ),
                        ],
                      ),
                    ],
                    const SettingsSectionLabel(ParentSettingsStrings.account),
                    SettingsGroup(
                      children: [
                        SettingsRow(
                          key: const ValueKey('payment-history'),
                          icon: Icons.receipt_long_outlined,
                          title: PaymentsStrings.paymentHistory,
                          subtitle: PaymentsStrings.paymentHistoryBody,
                          onTap: () => context.push(Routes.paymentHistory),
                        ),
                        SettingsRow(
                          icon: Icons.shield_outlined,
                          title: ParentSettingsStrings.privacyAndData,
                          subtitle: ParentSettingsStrings.privacyRowSubtitle,
                          onTap: () => _openPrivacy(context),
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

/// Opens a child's profile; a deletion requested or cancelled there shows here on return.
Future<void> _openChild(BuildContext context, String studentId) async {
  final cubit = context.read<ParentSettingsCubit>();
  await context.push(Routes.childProfile(studentId));
  cubit.refreshChildDeletions();
}

/// Opens Privacy & data. When the account deletion was requested there (the pages pop with
/// true), reloads so the pending-deletion banner shows.
Future<void> _openPrivacy(BuildContext context) async {
  final cubit = context.read<ParentSettingsCubit>();
  final requested = await context.push<bool>(Routes.privacy);
  if (!(requested ?? false) || !context.mounted) return;
  await cubit.refresh();
  final due = cubit.state.data?.settings.profile.deletionDueAt;
  if (due != null && context.mounted) {
    showSettingsMessage(
      context,
      ParentSettingsStrings.accountDeletionScheduled(due),
    );
  }
}

Future<void> _cancelAccountDeletion(BuildContext context) async {
  final cubit = context.read<ParentSettingsCubit>();
  final ok = await confirmCancelDeletion(
    context,
    ParentSettingsStrings.cancelAccountDeletionBody,
  );
  if (!ok) return;
  final failure = await cubit.cancelAccountDeletion();
  if (!context.mounted) return;
  showSettingsMessage(
    context,
    failure != null
        ? preferencesFailureMessage(failure)
        : ParentSettingsStrings.deletionCancelled,
  );
}

Future<void> _cancelChildDeletion(
  BuildContext context,
  String studentId,
  String name,
) async {
  final cubit = context.read<ParentSettingsCubit>();
  final ok = await confirmCancelDeletion(
    context,
    ParentSettingsStrings.cancelChildDeletionBody(name),
  );
  if (!ok) return;
  final failure = await cubit.cancelChildDeletion(studentId);
  if (!context.mounted) return;
  showSettingsMessage(
    context,
    failure != null
        ? preferencesFailureMessage(failure)
        : ParentSettingsStrings.deletionCancelled,
  );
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

Future<void> _pickReportTime(
  BuildContext context,
  ReportPreferences reports,
) async {
  final cubit = context.read<ParentSettingsCubit>();
  final picked = await showTimePicker(
    context: context,
    helpText: ParentSettingsStrings.timesInIst,
    initialTime: TimeOfDay(
      hour: reports.reportHour,
      minute: reports.reportMinute,
    ),
  );
  if (picked == null || !context.mounted) return;
  await savePreferencesAndReport(
    context,
    cubit.savePreferences(
      PreferencesUpdate(reportHour: picked.hour, reportMinute: picked.minute),
    ),
  );
}

Future<void> _editSchedule(
  BuildContext context,
  ChildStudySchedule schedule,
) async {
  final cubit = context.read<ParentSettingsCubit>();
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChildScheduleSheet(
      schedule: schedule,
      onSave: (update) =>
          cubit.savePreferences(PreferencesUpdate(children: [update])),
    ),
  );
  if ((saved ?? false) && context.mounted) {
    showSettingsMessage(context, ParentSettingsStrings.saved);
  }
}
