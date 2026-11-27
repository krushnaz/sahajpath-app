import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/student_login_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/widgets/setup_widgets.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/bloc/profile_lookup_cubit.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/profile_selection_strings.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// Route entry: uses the [Student] passed from the chooser, or looks it up by id.
class EnterPinRoute extends StatelessWidget {
  const EnterPinRoute({super.key, required this.studentId, this.student});

  final String studentId;
  final Student? student;

  @override
  Widget build(BuildContext context) {
    Widget page(Student s) => BlocProvider(
      create: (_) => sl<StudentLoginCubit>(),
      child: EnterPinPage(student: s),
    );
    final known = student;
    if (known != null && known.id == studentId) return page(known);
    return BlocProvider(
      create: (_) => ProfileLookupCubit(sl(), studentId)..load(),
      child: Scaffold(
        body: SafeArea(
          child: LoadStateView<ProfileLookupCubit, Student>(
            skeleton: SkeletonLayout.form,
            builder: (context, s) => page(s),
          ),
        ),
      ),
    );
  }
}

/// "Hi Aarav! Enter your PIN" — opens the child's own profile.
class EnterPinPage extends StatefulWidget {
  const EnterPinPage({super.key, required this.student});

  final Student student;

  static const pinLength = 4;

  @override
  State<EnterPinPage> createState() => _EnterPinPageState();
}

class _EnterPinPageState extends State<EnterPinPage> {
  var _pin = '';
  var _error = false;
  var _shakes = 0;
  Timer? _clear;

  @override
  void dispose() {
    _clear?.cancel();
    super.dispose();
  }

  void _digit(String digit) {
    if (_pin.length >= EnterPinPage.pinLength) return;
    setState(() {
      _pin += digit;
      _error = false;
    });
    if (_pin.length == EnterPinPage.pinLength) {
      context.read<StudentLoginCubit>().submit(
        studentId: widget.student.id,
        pin: _pin,
      );
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = false;
    });
  }

  void _showForgot() => showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ProfileSelectionStrings.forgotTitle,
              style: AppText.titleLarge,
            ),
            Gap.xs,
            Text(ProfileSelectionStrings.forgotBody, style: AppText.body),
            Gap.lg,
            PrimaryButton(
              label: ProfileSelectionStrings.gotIt,
              trailingArrow: false,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final student = widget.student;
    final height = MediaQuery.sizeOf(context).height;
    final isDemoBoy = student.id == DemoStudents.aarav.id;
    return BlocConsumer<StudentLoginCubit, StudentLoginState>(
      listener: (context, state) {
        if (state.session != null) {
          // The router takes the child into the learning app.
          context.read<SessionCubit>().signedIn(state.session!);
        } else if (state.failure != null || state.inputError != null) {
          setState(() {
            _error = true;
            _shakes++;
          });
          _clear?.cancel();
          _clear = Timer(const Duration(milliseconds: 900), () {
            if (mounted) setState(() => _pin = '');
          });
        }
      },
      builder: (context, state) {
        final message = state.failure == null
            ? ProfileSelectionStrings.wrongPin
            : state.failure!.code == 'INVALID_CREDENTIALS'
            ? ProfileSelectionStrings.wrongPin
            : failureMessage(l10n, state.failure!);
        return IllustratedScaffold(
          // Only the demo boy has character artwork; other children see the PIN lock.
          illustration: isDemoBoy ? AppAssets.boyWave : AppAssets.pinLock,
          headerColor: AppColors.headerSky,
          headerHeight: height * 0.33,
          illustrationAlignment: isDemoBoy
              ? const Alignment(0, -0.1)
              : const Alignment(0, 0.6),
          leading: AppBackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.profiles),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AccentHeadline([
                ProfileSelectionStrings.hi,
                ProfileSelectionStrings.nameExclaim(student.name),
                ProfileSelectionStrings.enterPin,
              ]),
              Gap.lg,
              Shake(
                trigger: _shakes,
                child: PinDots(
                  length: EnterPinPage.pinLength,
                  filled: _pin.length,
                  color: _error ? AppColors.danger : AppColors.primary,
                ),
              ),
              if (_error) ...[
                Gap.sm,
                Center(
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NumberPad(
                enabled: !state.busy,
                onDigit: _digit,
                onBackspace: _backspace,
              ),
              Gap.xs,
              LinkedText(
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(fontSize: 13),
                parts: [
                  ProfileSelectionStrings.forgotPrefix,
                  TextLink(ProfileSelectionStrings.askParent, _showForgot),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
