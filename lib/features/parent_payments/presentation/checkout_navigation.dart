import 'package:flutter/services.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';

/// What the checkout WebView does with a navigation.
enum CheckoutNavKind {
  /// Load it in the WebView.
  allow,

  /// `sahajpath://payment-result…`: close the WebView and confirm with the server.
  result,

  /// A UPI app link: hand it to Android, do not load it.
  external,

  /// Anything else: blocked.
  block,
}

class CheckoutNav {
  const CheckoutNav(this.kind, [this.result]);

  final CheckoutNavKind kind;

  /// Set for [CheckoutNavKind.result] when the address carried a paymentId.
  final CheckoutReturn? result;
}

/// UPI app schemes Razorpay Checkout links to on Android.
const upiAppSchemes = {
  'upi',
  'intent',
  'tez',
  'gpay',
  'phonepe',
  'paytmmp',
  'paytm',
  'bhim',
  'credpay',
};

/// Navigation policy for the checkout page (pure, unit-tested):
/// * the result address closes the page;
/// * UPI app links go to Android;
/// * https anywhere is allowed: Razorpay (`*.razorpay.com`), and card 3-D Secure / net-banking
///   pages, which are on each bank's own domain;
/// * plain http only on the API's own origin (local development);
/// * everything else (file:, javascript:, data:, other app schemes) is blocked.
CheckoutNav checkoutNavigation(String url, Uri checkoutUrl) {
  if (CheckoutReturn.isResultUrl(url)) {
    return CheckoutNav(CheckoutNavKind.result, CheckoutReturn.tryParse(url));
  }
  final uri = Uri.tryParse(url);
  if (uri == null) return const CheckoutNav(CheckoutNavKind.block);
  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'https') return const CheckoutNav(CheckoutNavKind.allow);
  if (scheme == 'http' &&
      uri.host == checkoutUrl.host &&
      uri.port == checkoutUrl.port) {
    return const CheckoutNav(CheckoutNavKind.allow);
  }
  if (scheme == 'about' && uri.path == 'blank') {
    return const CheckoutNav(CheckoutNavKind.allow);
  }
  if (upiAppSchemes.contains(scheme)) {
    return const CheckoutNav(CheckoutNavKind.external);
  }
  return const CheckoutNav(CheckoutNavKind.block);
}

/// Hands a UPI app link to Android (`sahajpath/external_app` in MainActivity: ACTION_VIEW, or
/// `Intent.parseUri` for `intent://`, always as a BROWSABLE intent with no explicit component).
/// Returns false when no app can open it or on other platforms.
abstract interface class ExternalAppLauncher {
  Future<bool> open(String url);
}

class PlatformExternalAppLauncher implements ExternalAppLauncher {
  const PlatformExternalAppLauncher();

  static const _channel = MethodChannel('sahajpath/external_app');

  @override
  Future<bool> open(String url) async {
    try {
      return await _channel.invokeMethod<bool>('openExternal', {'url': url}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
