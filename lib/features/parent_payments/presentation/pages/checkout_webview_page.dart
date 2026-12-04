import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/checkout_navigation.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Opens the API's checkout page (`GET /pay/:paymentId?t=…`, Razorpay Checkout) full screen.
/// Pops with the [CheckoutReturn] when the page redirects to `sahajpath://payment-result…`, or
/// null when the parent closes it. The result is only a hint: the caller confirms it with the
/// server. Navigation rules: [checkoutNavigation].
Future<CheckoutReturn?> openCheckoutPage(BuildContext context, Uri url) =>
    Navigator.of(context, rootNavigator: true).push<CheckoutReturn>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CheckoutWebViewPage(url: url),
      ),
    );

class CheckoutWebViewPage extends StatefulWidget {
  const CheckoutWebViewPage({
    super.key,
    required this.url,
    this.launcher = const PlatformExternalAppLauncher(),
  });

  final Uri url;
  final ExternalAppLauncher launcher;

  @override
  State<CheckoutWebViewPage> createState() => _CheckoutWebViewPageState();
}

class _CheckoutWebViewPageState extends State<CheckoutWebViewPage> {
  late final WebViewController _controller;
  var _loading = true;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => _setLoading(true),
          onPageFinished: (_) => _setLoading(false),
          onNavigationRequest: _onNavigation,
        ),
      )
      ..loadRequest(widget.url);
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    final nav = checkoutNavigation(request.url, widget.url);
    switch (nav.kind) {
      case CheckoutNavKind.allow:
        return NavigationDecision.navigate;
      case CheckoutNavKind.result:
        _finish(nav.result);
        return NavigationDecision.prevent;
      case CheckoutNavKind.external:
        _openExternal(request.url);
        return NavigationDecision.prevent;
      case CheckoutNavKind.block:
        return NavigationDecision.prevent;
    }
  }

  Future<void> _openExternal(String url) async {
    final opened = await widget.launcher.open(url);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(PaymentsStrings.noUpiApp)));
    }
  }

  void _finish(CheckoutReturn? result) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(result);
  }

  void _setLoading(bool value) {
    if (mounted && _loading != value) setState(() => _loading = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(PaymentsStrings.checkoutTitle),
        leading: IconButton(
          key: const ValueKey('checkout-close'),
          icon: const Icon(Icons.close_rounded),
          tooltip: PaymentsStrings.closeCheckout,
          onPressed: () => _finish(null),
        ),
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primary,
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
