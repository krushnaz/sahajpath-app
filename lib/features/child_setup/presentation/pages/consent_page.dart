import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/child_setup_strings.dart';
import 'package:sahajpath_app/features/child_setup/presentation/widgets/setup_widgets.dart';

/// Parent consent ("Your child's data is safe with us"). Required before a child profile is
/// created; the consent version is recorded with the profile.
class ConsentPage extends StatelessWidget {
  const ConsentPage({super.key});

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profiles);
    }
  }

  void _showDocNotReady(BuildContext context) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text(ChildSetupStrings.linkNotReady)),
    );

  @override
  Widget build(BuildContext context) {
    final accepted = context.select(
      (ChildSetupCubit c) => c.state.consentAccepted,
    );
    final height = MediaQuery.sizeOf(context).height;
    return IllustratedScaffold(
      illustration: AppAssets.shieldSafe,
      headerColor: AppColors.headerMint,
      headerHeight: height * 0.26,
      illustrationFit: BoxFit.cover,
      illustrationAlignment: const Alignment(0, -0.2),
      leading: AppBackButton(onPressed: () => _leave(context)),
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AccentHeadline([
            ChildSetupStrings.consentTitleA,
            ChildSetupStrings.consentTitleB,
          ]),
          Gap.lg,
          const TwoColumnGrid(
            gap: AppSpacing.xs,
            children: [
              _PromiseTile(
                icon: Icons.lock_outline_rounded,
                iconColor: AppColors.primaryBright,
                background: AppColors.primaryTint,
                title: ChildSetupStrings.storedTitle,
                body: ChildSetupStrings.storedBody,
              ),
              _PromiseTile(
                icon: Icons.visibility_off_outlined,
                iconColor: AppColors.warning,
                background: AppColors.warningTint,
                title: ChildSetupStrings.noAdsTitle,
                body: ChildSetupStrings.noAdsBody,
              ),
              _PromiseTile(
                icon: Icons.mic_none_rounded,
                iconColor: AppColors.success,
                background: AppColors.successTint,
                title: ChildSetupStrings.voiceTitle,
                body: ChildSetupStrings.voiceBody,
              ),
              _PromiseTile(
                icon: Icons.delete_outline_rounded,
                iconColor: AppColors.danger,
                background: AppColors.dangerTint,
                title: ChildSetupStrings.deleteTitle,
                body: ChildSetupStrings.deleteBody,
              ),
            ],
          ),
          Gap.md,
          MergeSemantics(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.xs),
              onTap: () =>
                  context.read<ChildSetupCubit>().acceptConsent(!accepted),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: accepted,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onChanged: (value) => context
                          .read<ChildSetupCubit>()
                          .acceptConsent(value ?? false),
                    ),
                  ),
                  Gap.sm,
                  Expanded(
                    child: LinkedText(
                      style: AppText.bodySmall,
                      parts: [
                        ChildSetupStrings.agreePrefix,
                        TextLink(
                          ChildSetupStrings.consentNotice,
                          () => _showDocNotReady(context),
                        ),
                        ChildSetupStrings.and,
                        TextLink(
                          ChildSetupStrings.privacyPolicy,
                          () => _showDocNotReady(context),
                        ),
                        '.',
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: ChildSetupStrings.agreeContinue,
            onPressed: accepted ? () => context.push(Routes.childSetup) : null,
          ),
          Gap.sm,
          Text(
            ChildSetupStrings.consentFooter,
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _PromiseTile extends StatelessWidget {
  const _PromiseTile({
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color iconColor;
  final Color background;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          Gap.xs,
          Text(title, style: AppText.labelSmall.copyWith(fontSize: 13)),
          const SizedBox(height: 2),
          Text(body, style: AppText.caption.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}
