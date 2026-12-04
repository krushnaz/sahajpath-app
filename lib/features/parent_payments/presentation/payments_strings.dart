import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';

/// English copy for plans and payments (parent app only).
abstract final class PaymentsStrings {
  static const planSection = 'Plan';
  static const upgradeRenew = 'Upgrade / Renew plan';
  static const upgradeRenewBody =
      'See the current plan, prices and paid-until date';
  static const paymentHistory = 'Payment history';
  static const paymentHistoryBody = 'Plans bought for your children';

  static String planTitle(String child) =>
      child.isEmpty ? 'Plan' : '$child’s plan';
  static const currentPlan = 'Current plan';
  static String paidUntil(DateTime d) => 'Paid until ${date(d)}';
  static const noExpiry = 'No end date';
  static const freePlan = 'Free plan';
  static const options = 'Upgrade or renew';
  static const notAvailable = 'Upgrades are not available yet';
  static const notAvailableBody =
      'Paid plans cannot be bought in the app right now. Your child keeps learning on the '
      'current plan.';
  static const demoBadge = 'DEMO PRICES · no real payment';
  static const demoBody =
      'Demo mode: sample prices. Buying completes at once and no money is taken.';
  static const renew = 'Renew';
  static const buy = 'Buy';
  static const extendsNote =
      'Renewing the same plan adds the time after the current paid-until date. A different '
      'plan starts today. One-time payment, no auto-renew.';
  static const processing = 'Confirming your payment…';
  static const checkoutTitle = 'Secure payment';
  static const closeCheckout = 'Close payment';
  static const noUpiApp =
      'Could not open a UPI app. Use another UPI option, a card or net banking.';

  static String period(PlanPeriod? p) => switch (p) {
    PlanPeriod.monthly => 'Monthly',
    PlanPeriod.yearly => 'Yearly',
    null => '',
  };

  static String perPeriod(PlanPeriod p) => switch (p) {
    PlanPeriod.monthly => '/ month',
    PlanPeriod.yearly => '/ year',
  };

  static String optionTitle(PlanOption o) => '${o.name} · ${period(o.period)}';

  // Outcomes.
  static String activeUntil(String plan, DateTime? until) {
    final label = plan.toLowerCase().endsWith('plan') ? plan : '$plan plan';
    return until == null
        ? '$label is active'
        : '$label active until ${date(until)}';
  }

  static const paymentSuccessTitle = 'Payment successful';
  static const paymentFailed =
      'The payment did not go through. No plan was changed. You can try again.';
  static const paymentCancelled = 'Payment cancelled. No money was taken.';
  static const paymentPending =
      'We are still confirming your payment with the bank. Check Payment history in a few '
      'minutes; the plan starts as soon as it is confirmed.';
  static const notPurchasable = 'This plan cannot be bought right now.';
  static const orderFailed =
      'Could not start the payment. Check your connection and try again.';
  static const ok = 'OK';

  // History.
  static const historyEmpty = 'No payments yet.';
  static const showOlder = 'Show older payments';
  static const loadMoreFailed = 'Could not load older payments.';
  static String status(PaymentStatus s) => switch (s) {
    PaymentStatus.paid => 'Paid',
    PaymentStatus.failed => 'Failed',
    PaymentStatus.created => 'Not completed',
  };

  static String historyLine(PaymentRecord p, String child) => [
    if (child.isNotEmpty) child,
    if (p.period != null) period(p.period),
    if (p.createdAt case final at?) date(at),
  ].join(' · ');

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// "5 Jan 2027".
  static String date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';
}
