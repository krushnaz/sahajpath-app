import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';

/// Privacy & data: consent record, where data lives, retention, and the danger zone.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<PrivacyCubit, PrivacyView>(
          skeleton: SkeletonLayout.list,
          builder: (context, view) => Column(
            children: [
              PageHeader(
                title: ParentSettingsStrings.privacyTitle,
                subtitle: ParentSettingsStrings.privacySubtitle(
                  view.childNames,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  child: _Body(view: view),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.view});

  final PrivacyView view;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PrivacyCubit>();
    final privacy = view.privacy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ConsentCard(consent: privacy.consent),
        const SettingsSectionLabel(ParentSettingsStrings.yourData),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.language_rounded,
              title: ParentSettingsStrings.dataStoredIn,
              value: privacy.dataRegion,
              onTap: () => showComingNext(context),
            ),
            SettingsRow(
              icon: Icons.download_rounded,
              title: ParentSettingsStrings.downloadData,
              subtitle: ParentSettingsStrings.downloadDataBody,
              onTap: () => showComingNext(context),
            ),
            SettingsRow(
              icon: Icons.visibility_off_outlined,
              title: ParentSettingsStrings.voiceRecordings,
              subtitle: ParentSettingsStrings.voiceBody(
                privacy.voiceRetentionDays,
              ),
              onTap: () => showComingNext(context),
            ),
            SettingsRow(
              icon: Icons.chat_outlined,
              title: ParentSettingsStrings.keepChats,
              subtitle: ParentSettingsStrings.keepChatsBody,
              trailing: Switch(
                value: privacy.keepTutorChats,
                onChanged: (v) =>
                    saveAndReport(context, cubit.setKeepTutorChats(v)),
              ),
            ),
          ],
        ),
        const SettingsSectionLabel(
          ParentSettingsStrings.dangerZone,
          color: AppColors.danger,
        ),
        Callout(
          color: AppColors.dangerTint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ParentSettingsStrings.dangerBody,
                style: AppText.bodySmall.copyWith(color: AppColors.ink),
              ),
              Gap.md,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: privacy.consent.active
                          ? () => _withdraw(context)
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        textStyle: AppText.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          ParentSettingsStrings.withdrawConsent,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                  Gap.xs,
                  Expanded(
                    child: FilledButton(
                      // A requested deletion returns to Settings, which shows the banner.
                      onPressed: () async {
                        final requested = await context.push<bool>(
                          Routes.deleteAccount,
                        );
                        if ((requested ?? false) && context.mounted) {
                          context.pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        textStyle: AppText.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text(ParentSettingsStrings.deleteAccount),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _withdraw(BuildContext context) async {
    final cubit = context.read<PrivacyCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(ParentSettingsStrings.withdrawTitle),
        content: const Text(ParentSettingsStrings.withdrawBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(ParentSettingsStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text(ParentSettingsStrings.withdraw),
          ),
        ],
      ),
    );
    if (!(ok ?? false)) return;
    final failure = await cubit.withdrawConsent();
    if (!context.mounted) return;
    if (failure != null) {
      showSaveFailure(context, failure);
    } else {
      showSettingsMessage(context, ParentSettingsStrings.withdrawn);
    }
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.consent});

  final ConsentRecord consent;

  @override
  Widget build(BuildContext context) {
    final active = consent.active;
    final color = active ? AppColors.success : AppColors.warningText;
    return Callout(
      color: active ? AppColors.successTint : AppColors.warningTint,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            active ? Icons.verified_user_rounded : Icons.pause_circle_rounded,
            color: color,
            size: 22,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active
                      ? ParentSettingsStrings.consentGiven
                      : ParentSettingsStrings.consentWithdrawn,
                  style: AppText.labelSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  ParentSettingsStrings.consentLine(consent),
                  style: AppText.caption,
                ),
                Gap.xxs,
                LinkButton(
                  label: ParentSettingsStrings.readNotice,
                  onPressed: () => showComingNext(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
