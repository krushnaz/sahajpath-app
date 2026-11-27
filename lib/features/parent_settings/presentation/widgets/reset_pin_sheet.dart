import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/bloc/parent_settings_cubits.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';

/// Bottom sheet: set a child's new PIN, then confirm it. Pops `true` once saved.
class ResetPinSheet extends StatelessWidget {
  const ResetPinSheet({super.key, required this.childName});

  final String childName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ResetPinCubit, ResetPinState>(
      listener: (context, state) {
        if (state.done) Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final cubit = context.read<ResetPinCubit>();
        final confirming = state.stage == PinStage.confirm;
        final message = state.failure != null
            ? failureMessage(l10n, state.failure!)
            : state.mismatch
            ? ParentSettingsStrings.pinMismatch
            : null;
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  confirming
                      ? ParentSettingsStrings.confirmPinTitle
                      : ParentSettingsStrings.newPinTitle(childName),
                  style: AppText.titleLarge,
                ),
                Gap.xxs,
                Text(
                  confirming
                      ? ParentSettingsStrings.confirmPinBody
                      : ParentSettingsStrings.newPinBody,
                  style: AppText.bodySmall,
                ),
                Gap.lg,
                PinDots(
                  length: ResetPinState.length,
                  filled: state.current.length,
                  color: message != null ? AppColors.danger : AppColors.primary,
                ),
                SizedBox(
                  height: 36,
                  child: Center(
                    child: state.busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : message == null
                        ? null
                        : Text(
                            message,
                            style: AppText.caption.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                  ),
                ),
                NumberPad(
                  enabled: !state.busy,
                  onDigit: cubit.addDigit,
                  onBackspace: cubit.backspace,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
