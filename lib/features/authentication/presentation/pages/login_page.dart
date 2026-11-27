import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/auth_strings.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';

/// Parent sign-in, step 1: mobile number ("Let's get started").
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final _controller = TextEditingController(
    text: context.read<OtpLoginCubit>().state.phone,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<OtpLoginCubit>().submitPhone(
      _controller.text.replaceAll(' ', ''),
    );
  }

  void _showDocNotReady() => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text(AuthStrings.linkNotReady)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return BlocConsumer<OtpLoginCubit, OtpLoginState>(
      listenWhen: (a, b) => a.step != b.step || a.failure != b.failure,
      listener: (context, state) {
        if (state.step == OtpStep.code) {
          context.push(Routes.verifyOtp);
        } else if (state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, state.failure!))),
            );
        }
      },
      builder: (context, state) {
        final phoneError = state.inputError == LoginInputError.phone;
        return IllustratedScaffold(
          illustration: AppAssets.parentChildWave,
          headerColor: AppColors.headerSky,
          headerHeight: height * 0.44,
          illustrationAlignment: const Alignment(0, 0.35),
          leading: AppBackButton(onPressed: () => context.go(Routes.welcome)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AccentHeadline([
                AuthStrings.loginTitleA,
                AuthStrings.loginTitleB,
              ]),
              Gap.xs,
              Text(AuthStrings.loginBody, style: AppText.body),
              Gap.lg,
              Text(AuthStrings.mobileLabel, style: AppText.labelSmall),
              Gap.xs,
              _PhoneField(
                controller: _controller,
                error: phoneError,
                onSubmitted: _submit,
              ),
              Gap.xs,
              if (phoneError)
                Text(
                  AuthStrings.mobileInvalid,
                  style: AppText.caption.copyWith(color: AppColors.danger),
                )
              else
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 14,
                      color: AppColors.success,
                    ),
                    Gap.xs,
                    Expanded(
                      child: Text(
                        AuthStrings.privateNote,
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: AuthStrings.continueLabel,
                loading: state.busy,
                onPressed: _submit,
              ),
              Gap.sm,
              LinkedText(
                parts: [
                  AuthStrings.termsPrefix,
                  TextLink(AuthStrings.terms, _showDocNotReady),
                  AuthStrings.and,
                  TextLink(AuthStrings.privacy, _showDocNotReady),
                  '.',
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "🇮🇳 +91 ⌄ | 98765 43210" field. India-only for now (+91 is fixed).
class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.controller,
    required this.error,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool error;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.fieldHeight + 4,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: error ? AppColors.danger : AppColors.border,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          const Text('🇮🇳', style: TextStyle(fontSize: 16)),
          Gap.xs,
          Text(
            AuthStrings.countryCode,
            style: AppText.label.copyWith(fontWeight: FontWeight.w500),
          ),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textSubtle,
          ),
          Container(
            width: 1,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            color: AppColors.border,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
                _PhoneSpacingFormatter(),
              ],
              style: AppText.titleLarge.copyWith(fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                hintText: AuthStrings.mobileHint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inserts the space after the 5th digit ("98765 43210").
class _PhoneSpacingFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(' ', '');
    final spaced = digits.length > 5
        ? '${digits.substring(0, 5)} ${digits.substring(5)}'
        : digits;
    return TextEditingValue(
      text: spaced,
      selection: TextSelection.collapsed(offset: spaced.length),
    );
  }
}
