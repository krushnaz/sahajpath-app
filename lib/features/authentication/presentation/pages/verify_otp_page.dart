import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/auth_strings.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';

/// Parent sign-in, step 2: the 6-digit SMS code ("Check your SMS").
class VerifyOtpPage extends StatefulWidget {
  const VerifyOtpPage({super.key});

  static const resendSeconds = 30;

  @override
  State<VerifyOtpPage> createState() => _VerifyOtpPageState();
}

class _VerifyOtpPageState extends State<VerifyOtpPage> {
  final _code = TextEditingController();
  Timer? _timer;
  var _secondsLeft = VerifyOtpPage.resendSeconds;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = VerifyOtpPage.resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) timer.cancel();
      setState(() => _secondsLeft--);
    });
  }

  void _resend() {
    _code.clear();
    context.read<OtpLoginCubit>().resend();
    _startCountdown();
  }

  /// Back to the phone step. Resets the flow first, so a code request still in flight cannot
  /// reopen this screen, and works even when this screen has nothing below it to pop to.
  void _changeNumber() {
    context.read<OtpLoginCubit>().changeNumber();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return PopScope(
      // Leaving this screen always returns the flow to the phone step.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) context.read<OtpLoginCubit>().changeNumber();
      },
      child: BlocConsumer<OtpLoginCubit, OtpLoginState>(
        listenWhen: (a, b) => a.session != b.session || a.failure != b.failure,
        listener: (context, state) {
          if (state.session != null) {
            // The router redirect takes the parent on from here.
            context.read<SessionCubit>().signedIn(state.session!);
          } else if (state.failure != null) {
            _code.clear();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(failureMessage(l10n, state.failure!))),
              );
          }
        },
        builder: (context, state) {
          final error =
              state.inputError == LoginInputError.otp || state.failure != null;
          return IllustratedScaffold(
            illustration: AppAssets.smsPhone,
            headerColor: AppColors.headerCream,
            headerHeight: height * 0.4,
            illustrationFit: BoxFit.contain,
            leading: AppBackButton(onPressed: _changeNumber),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AccentHeadline([
                  AuthStrings.otpTitleA,
                  AuthStrings.otpTitleB,
                ]),
                Gap.xs,
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        AuthStrings.codeSentTo(
                          AuthStrings.formatPhone(state.phone),
                        ),
                        style: AppText.bodySmall.copyWith(fontSize: 15),
                      ),
                    ),
                    Gap.xs,
                    _ChangeChip(onTap: _changeNumber),
                  ],
                ),
                Gap.lg,
                OtpBoxes(
                  controller: _code,
                  error: error,
                  onChanged: (value) {
                    setState(() {});
                    if (value.length == 6) {
                      context.read<OtpLoginCubit>().submitOtp(value);
                    }
                  },
                ),
                Gap.md,
                Row(
                  children: [
                    const Flexible(
                      child: InfoPill(
                        label: AuthStrings.autoReading,
                        icon: Icons.mail_rounded,
                        background: AppColors.primaryTint,
                        foreground: AppColors.primary,
                      ),
                    ),
                    Gap.xs,
                    const Spacer(),
                    if (_secondsLeft > 0)
                      Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: AppColors.textSubtle,
                          ),
                          Gap.xxs,
                          Text(
                            AuthStrings.resendIn(_secondsLeft),
                            style: AppText.caption,
                            maxLines: 1,
                          ),
                        ],
                      )
                    else
                      LinkButton(
                        label: AuthStrings.resend,
                        onPressed: state.busy ? null : _resend,
                      ),
                  ],
                ),
              ],
            ),
            bottom: PrimaryButton(
              label: AuthStrings.verify,
              trailingArrow: false,
              loading: state.busy,
              onPressed: _code.text.length == 6
                  ? () => context.read<OtpLoginCubit>().submitOtp(_code.text)
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryTint,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_outlined,
                size: 14,
                color: AppColors.primary,
              ),
              Gap.xxs,
              Text(
                AuthStrings.change,
                style: AppText.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
