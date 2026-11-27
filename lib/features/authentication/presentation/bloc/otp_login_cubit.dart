import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';

enum OtpStep { phone, code }

enum LoginInputError { phone, otp }

class OtpLoginState extends Equatable {
  const OtpLoginState({
    this.step = OtpStep.phone,
    this.phone = '',
    this.busy = false,
    this.inputError,
    this.failure,
    this.session,
  });

  final OtpStep step;

  /// 10-digit national number, without +91.
  final String phone;
  final bool busy;
  final LoginInputError? inputError;
  final Failure? failure;

  /// Set once verification succeeds.
  final AuthSession? session;

  OtpLoginState copyWith({
    OtpStep? step,
    String? phone,
    bool? busy,
    LoginInputError? inputError,
    Failure? failure,
    AuthSession? session,
  }) => OtpLoginState(
    step: step ?? this.step,
    phone: phone ?? this.phone,
    busy: busy ?? this.busy,
    inputError: inputError,
    failure: failure,
    session: session ?? this.session,
  );

  @override
  List<Object?> get props => [step, phone, busy, inputError, failure, session];
}

/// Parent sign-in: mobile number then one-time code.
class OtpLoginCubit extends Cubit<OtpLoginState> {
  OtpLoginCubit({required this._requestOtp, required this._verifyOtp})
    : super(const OtpLoginState());

  final RequestOtp _requestOtp;
  final VerifyOtp _verifyOtp;

  static final _indianMobile = RegExp(r'^[6-9]\d{9}$');
  static final _otp = RegExp(r'^\d{6}$');

  static bool isValidPhone(String value) => _indianMobile.hasMatch(value);

  Future<void> submitPhone(String input) async {
    final phone = input.trim();
    if (!isValidPhone(phone)) {
      emit(state.copyWith(phone: phone, inputError: LoginInputError.phone));
      return;
    }
    await _sendCode(phone);
  }

  Future<void> resend() => _sendCode(state.phone);

  Future<void> _sendCode(String phone) async {
    emit(state.copyWith(phone: phone, busy: true));
    try {
      await _requestOtp('+91$phone');
      emit(state.copyWith(step: OtpStep.code, busy: false));
    } on Failure catch (failure) {
      emit(state.copyWith(busy: false, failure: failure));
    }
  }

  Future<void> submitOtp(String input) async {
    final code = input.trim();
    if (!_otp.hasMatch(code)) {
      emit(state.copyWith(inputError: LoginInputError.otp));
      return;
    }
    emit(state.copyWith(busy: true));
    try {
      final session = await _verifyOtp(phone: '+91${state.phone}', otp: code);
      emit(state.copyWith(busy: false, session: session));
    } on Failure catch (failure) {
      emit(state.copyWith(busy: false, failure: failure));
    }
  }

  void changeNumber() => emit(OtpLoginState(phone: state.phone));
}
