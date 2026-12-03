@Tags(['screenshot'])
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/pages/login_page.dart';
import 'package:sahajpath_app/features/authentication/presentation/pages/verify_otp_page.dart';
import 'package:sahajpath_app/features/onboarding/presentation/pages/splash_page.dart';
import 'package:sahajpath_app/features/onboarding/presentation/pages/welcome_page.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';

import '../support/screenshot.dart';

void main() {
  OtpLoginCubit otpCubit({String phone = ''}) {
    final repo = MockAuthRepository(MockStudentRepository());
    final cubit = OtpLoginCubit(
      requestOtp: RequestOtp(repo),
      verifyOtp: VerifyOtp(repo),
    );
    if (phone.isNotEmpty) {
      cubit.emit(OtpLoginState(phone: phone, step: OtpStep.code));
    }
    return cubit;
  }

  testWidgets('05 splash', (t) => shoot(t, '05_splash', const SplashPage()));
  testWidgets('05 welcome', (t) => shoot(t, '05_welcome', const WelcomePage()));
  testWidgets(
    '06 phone login',
    (t) => shoot(
      t,
      '06_phone_login',
      const LoginPage(),
      providers: [BlocProvider<OtpLoginCubit>(create: (_) => otpCubit())],
    ),
  );
  testWidgets(
    '06 verify code',
    (t) => shoot(
      t,
      '06_verify_code',
      const VerifyOtpPage(),
      providers: [
        BlocProvider<OtpLoginCubit>(
          create: (_) => otpCubit(phone: '9876543210'),
        ),
      ],
    ),
  );
}
