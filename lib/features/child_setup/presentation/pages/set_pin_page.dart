import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/set_pin_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/child_setup_strings.dart';
import 'package:sahajpath_app/features/child_setup/presentation/widgets/setup_widgets.dart';

/// Route entry: provides a [SetPinCubit] for the child just created. Without a created child
/// (e.g. a stale deep link) it sends the parent back to the profile chooser.
class SetPinRoute extends StatelessWidget {
  const SetPinRoute({super.key});

  @override
  Widget build(BuildContext context) {
    final created = context.read<ChildSetupCubit>().state.created;
    if (created == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.go(Routes.profiles),
      );
      return const Scaffold(body: LoadingView(layout: SkeletonLayout.form));
    }
    return BlocProvider(
      create: (_) => SetPinCubit(studentId: created.id, setPin: sl()),
      child: const SetPinPage(),
    );
  }
}

/// "Set Aarav's secret PIN" then "Type it once more".
class SetPinPage extends StatefulWidget {
  const SetPinPage({super.key});

  @override
  State<SetPinPage> createState() => _SetPinPageState();
}

class _SetPinPageState extends State<SetPinPage> {
  var _shakes = 0;
  Timer? _clear;

  @override
  void dispose() {
    _clear?.cancel();
    super.dispose();
  }

  /// Back goes from "Type it once more" to the first PIN. Leaving without a PIN is allowed only
  /// after confirming: the child then shows "Set PIN" on the profile chooser.
  Future<void> _back() async {
    if (context.read<SetPinCubit>().back()) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(ChildSetupStrings.pinLaterTitle, style: AppText.title),
        content: Text(ChildSetupStrings.pinLaterBody, style: AppText.bodySmall),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(ChildSetupStrings.pinLaterStay),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(ChildSetupStrings.pinLaterLeave),
          ),
        ],
      ),
    );
    if ((leave ?? false) && mounted) context.go(Routes.profiles);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name =
        context.select((ChildSetupCubit c) => c.state.created?.name) ?? '';
    final height = MediaQuery.sizeOf(context).height;
    return BlocConsumer<SetPinCubit, SetPinState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case PinStatus.mismatch:
            setState(() => _shakes++);
            _clear?.cancel();
            _clear = Timer(
              const Duration(milliseconds: 900),
              () =>
                  mounted ? context.read<SetPinCubit>().clearMismatch() : null,
            );
          case PinStatus.saved:
            context.go(Routes.setupDone);
          case PinStatus.failed:
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(failureMessage(l10n, state.failure!))),
              );
          case PinStatus.editing || PinStatus.saving:
            break;
        }
      },
      builder: (context, state) {
        final confirm = state.stage == PinStage.confirm;
        final cubit = context.read<SetPinCubit>();
        final dotColor = switch (state.status) {
          PinStatus.mismatch => AppColors.danger,
          PinStatus.saving || PinStatus.saved => AppColors.success,
          _ => AppColors.primary,
        };
        // This screen is opened with go(), so system Back reaches the app-wide handler first;
        // a listener here takes priority and keeps the confirm step.
        return BackButtonListener(
          onBackButtonPressed: () async {
            await _back();
            return true;
          },
          child: IllustratedScaffold(
            key: ValueKey(state.stage),
            illustration: confirm ? AppAssets.shieldSafe : AppAssets.pinLock,
            headerColor: confirm ? AppColors.headerMint : AppColors.headerSky,
            headerHeight: height * (confirm ? 0.3 : 0.26),
            illustrationAlignment: confirm
                ? const Alignment(0, 0.2)
                : const Alignment(0, 0.6),
            leading: AppBackButton(onPressed: _back),
            tags: confirm
                ? const []
                : [
                    PositionedTag(
                      left: AppSpacing.page,
                      top: 60,
                      child: FloatingTag(
                        label:
                            '${ChildSetupStrings.onlyName(name)}${ChildSetupStrings.onlyKnows}',
                        emoji: '🤫',
                        angle: 3 * math.pi / 180,
                        leading: const Icon(
                          Icons.lock_rounded,
                          size: 16,
                          color: AppColors.primaryBright,
                        ),
                      ),
                    ),
                  ],
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AccentHeadline(
                  confirm
                      ? const [
                          ChildSetupStrings.confirmTitleA,
                          ChildSetupStrings.confirmTitleB,
                        ]
                      : [
                          ChildSetupStrings.setPinTitleA(name),
                          ChildSetupStrings.setPinTitleB,
                        ],
                ),
                Gap.xs,
                Text(
                  confirm
                      ? ChildSetupStrings.confirmBody
                      : ChildSetupStrings.setPinBody(name),
                  style: AppText.body,
                ),
                Gap.lg,
                Shake(
                  trigger: _shakes,
                  child: PinDots(
                    length: SetPinState.length,
                    filled: state.input.length,
                    color: dotColor,
                  ),
                ),
                Gap.md,
                Center(child: _PinMessage(state: state)),
              ],
            ),
            bottom: NumberPad(
              enabled:
                  state.status != PinStatus.saving &&
                  state.status != PinStatus.saved,
              onDigit: cubit.addDigit,
              onBackspace: cubit.backspace,
            ),
          ),
        );
      },
    );
  }
}

class _PinMessage extends StatelessWidget {
  const _PinMessage({required this.state});

  final SetPinState state;

  @override
  Widget build(BuildContext context) {
    if (state.status == PinStatus.mismatch) {
      return const StatusLine(
        text: ChildSetupStrings.pinsDiffer,
        color: AppColors.danger,
        icon: Icons.close_rounded,
      );
    }
    if (state.status == PinStatus.saving || state.status == PinStatus.saved) {
      return const StatusLine(text: ChildSetupStrings.pinsMatch);
    }
    if (state.stage == PinStage.confirm) return const SizedBox(height: 18);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 16,
          color: AppColors.textSubtle,
        ),
        Gap.xs,
        Text(ChildSetupStrings.avoidHint, style: AppText.caption),
      ],
    );
  }
}
