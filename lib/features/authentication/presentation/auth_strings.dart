/// English copy for parent sign-in, verbatim from the approved design.
abstract final class AuthStrings {
  static const loginTitleA = 'Let’s get ';
  static const loginTitleB = 'started';
  static const loginBody =
      'Enter the parent’s mobile number. We’ll text you a 6-digit code.';
  static const mobileLabel = 'Mobile number';
  static const mobileHint = '98765 43210';
  static const countryCode = '+91';
  static const mobileInvalid = 'Enter a valid 10-digit mobile number';
  static const privateNote = '100% private — we never call or spam.';
  static const continueLabel = 'Continue';
  static const termsPrefix = 'By continuing you agree to our ';
  static const terms = 'Terms';
  static const and = ' and ';
  static const privacy = 'Privacy Policy';

  static const otpTitleA = 'Check your ';
  static const otpTitleB = 'SMS';
  static String codeSentTo(String phone) => 'Code sent to +91 $phone';
  static const change = 'Change';
  static const autoReading = 'Auto-reading SMS…';
  static String resendIn(int seconds) =>
      'Resend in 0:${seconds.toString().padLeft(2, '0')}';
  static const resend = 'Resend code';
  static const verify = 'Verify';
  static const otpInvalid = 'Enter the 6-digit code';
  static const linkNotReady = 'This document opens in the next build.';

  /// Formats a 10-digit number as "98765 43210".
  static String formatPhone(String digits) => digits.length == 10
      ? '${digits.substring(0, 5)} ${digits.substring(5)}'
      : digits;
}
