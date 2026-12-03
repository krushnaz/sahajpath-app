import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';

class _Repo extends Mock implements AuthRepository {}

void main() {
  test('"Change" wins over a code request that finishes later', () async {
    final repo = _Repo();
    final pending = Completer<void>();
    when(() => repo.requestOtp(any())).thenAnswer((_) => pending.future);
    final cubit = OtpLoginCubit(
      requestOtp: RequestOtp(repo),
      verifyOtp: VerifyOtp(repo),
    );

    final sending = cubit.submitPhone('9876543210');
    cubit.changeNumber(); // parent taps "Change" while the SMS is still being sent
    pending.complete();
    await sending;

    expect(
      cubit.state.step,
      OtpStep.phone,
      reason: 'must not jump back to the code screen',
    );
    expect(
      cubit.state.phone,
      '9876543210',
      reason: 'number kept so it can be edited',
    );
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });
}
