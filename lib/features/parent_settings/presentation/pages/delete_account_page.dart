import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';

/// Delete the parent account and every child's data. The parent must type DELETE first.
/// The request runs after a 7-day cancel window (ACC-07), so on success the parent returns to
/// Settings, which shows the pending deletion with "Cancel deletion".
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return BlocConsumer<DeleteAccountCubit, DeleteAccountState>(
      listenWhen: (a, b) => a.deleted != b.deleted || a.failure != b.failure,
      listener: (context, state) {
        if (state.deleted) {
          // The account stays usable during the cancel window: back to Settings, which shows
          // "Your account will be deleted on …" with "Cancel deletion".
          if (context.canPop()) {
            context.pop(true);
          } else {
            context.go(Routes.parentSettings);
          }
        } else if (state.failure != null) {
          showSettingsMessage(context, failureMessage(l10n, state.failure!));
        }
      },
      builder: (context, state) {
        final cubit = context.read<DeleteAccountCubit>();
        return Scaffold(
          backgroundColor: AppColors.surface,
          // The back button is pinned above the scrolling hero and form.
          body: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Header(height: height * 0.24),
                          Transform.translate(
                            offset: const Offset(0, -AppRadius.sheet),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(AppRadius.sheet),
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.page,
                                AppSpacing.xl,
                                AppSpacing.page,
                                0,
                              ),
                              child: _Body(
                                state: state,
                                controller: _controller,
                                onChanged: cubit.setConfirmText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.xs,
                        AppSpacing.page,
                        0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PrimaryButton(
                            label: ParentSettingsStrings.deleteEverything,
                            trailingArrow: false,
                            color: AppColors.danger,
                            loading: state.busy,
                            onPressed: state.canDelete ? cubit.delete : null,
                          ),
                          LinkButton(
                            label: ParentSettingsStrings.downloadFirst,
                            icon: Icons.download_rounded,
                            style: AppText.label,
                            onPressed: () => showComingNext(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: AppSpacing.page,
                top: MediaQuery.paddingOf(context).top + AppSpacing.xs,
                child: const AppBackButton(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      height: height + top + AppRadius.sheet,
      color: AppColors.dangerTint,
      padding: EdgeInsets.only(top: top),
      child: Stack(
        children: [
          Align(
            alignment: const Alignment(0, -0.1),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.delete_rounded,
                size: 44,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.controller,
    required this.onChanged,
  });

  final DeleteAccountState state;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            ParentSettingsStrings.deleteTitle,
            style: AppText.display,
          ),
        ),
        Gap.sm,
        Text(
          ParentSettingsStrings.deleteBody(state.names),
          style: AppText.body,
        ),
        Gap.md,
        for (final item in const [
          ParentSettingsStrings.deleteItem1,
          ParentSettingsStrings.deleteItem2,
          ParentSettingsStrings.deleteItem3,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                const Icon(
                  Icons.cancel_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                Gap.sm,
                Expanded(
                  child: Text(
                    item,
                    style: AppText.bodySmall.copyWith(color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
        Gap.xs,
        Text(ParentSettingsStrings.typeDelete, style: AppText.labelSmall),
        Gap.xs,
        TextField(
          controller: controller,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          style: AppText.label.copyWith(fontWeight: FontWeight.w500),
          decoration: const InputDecoration(
            hintText: DeleteAccountState.confirmWord,
          ),
        ),
        Gap.xs,
        Text(ParentSettingsStrings.deleteNote, style: AppText.caption),
      ],
    );
  }
}
