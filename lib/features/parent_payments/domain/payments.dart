import 'package:equatable/equatable.dart';

/// Step 9 payments (Razorpay, one-time purchase of a plan for a period). Parent-only: children
/// never see prices or payment screens. Contract: docs/API_DOCUMENTATION.md, "Step 9 — payments
/// with Razorpay". Amounts are integer paise (INR) and are always computed by the server.

enum PlanPeriod {
  monthly('MONTHLY'),
  yearly('YEARLY');

  const PlanPeriod(this.wire);

  final String wire;

  static PlanPeriod? fromWire(String? value) {
    for (final p in values) {
      if (p.wire == value) return p;
    }
    return null;
  }
}

enum PaymentStatus {
  created('CREATED'),
  paid('PAID'),
  failed('FAILED');

  const PaymentStatus(this.wire);

  final String wire;

  /// Unknown values read as [created] (not yet confirmed), never as paid.
  static PaymentStatus fromWire(String? value) {
    for (final s in values) {
      if (s.wire == value) return s;
    }
    return created;
  }
}

/// The child's plan now. [paidUntil] is null for the free default plan and for staff-assigned
/// plans that never expire.
class CurrentPlan extends Equatable {
  const CurrentPlan({required this.planCode, this.paidUntil});

  final String planCode;
  final DateTime? paidUntil;

  @override
  List<Object?> get props => [planCode, paidUntil];
}

/// One thing the parent can buy: a priced, non-default plan for one period.
class PlanOption extends Equatable {
  const PlanOption({
    required this.planCode,
    required this.name,
    required this.period,
    required this.amountPaise,
  });

  final String planCode;
  final String name;
  final PlanPeriod period;
  final int amountPaise;

  @override
  List<Object?> get props => [planCode, name, period, amountPaise];
}

/// `GET /students/:id/payments/plans`. [demo] marks sample prices from the mock repository
/// (USE_MOCK_DATA), which the screen labels as demo.
class PaymentPlans extends Equatable {
  const PaymentPlans({
    required this.current,
    required this.options,
    this.demo = false,
  });

  final CurrentPlan current;
  final List<PlanOption> options;
  final bool demo;

  /// Display name of the current plan: the option's name when one matches, else the code in
  /// title case ("BASIC" → "Basic").
  String get currentName => planName(current.planCode, options);

  @override
  List<Object?> get props => [current, options, demo];
}

/// `POST /students/:id/payments/orders`. [simulated] is a mock-mode order that completes
/// without a checkout page.
class PaymentOrder extends Equatable {
  const PaymentOrder({
    required this.paymentId,
    required this.razorpayOrderId,
    required this.amountPaise,
    required this.currency,
    required this.keyId,
    required this.checkoutUrl,
    this.simulated = false,
  });

  final String paymentId;
  final String razorpayOrderId;
  final int amountPaise;
  final String currency;
  final String keyId;
  final Uri? checkoutUrl;
  final bool simulated;

  @override
  List<Object?> get props => [
    paymentId,
    razorpayOrderId,
    amountPaise,
    currency,
    keyId,
    checkoutUrl,
    simulated,
  ];
}

/// `PaymentView`.
class PaymentRecord extends Equatable {
  const PaymentRecord({
    required this.id,
    required this.studentId,
    required this.planCode,
    required this.period,
    required this.amountPaise,
    required this.currency,
    required this.status,
    required this.createdAt,
    this.paidAt,
    this.paidUntil,
  });

  final String id;
  final String studentId;
  final String planCode;
  final PlanPeriod? period;
  final int amountPaise;
  final String currency;
  final PaymentStatus status;
  final DateTime? createdAt;
  final DateTime? paidAt;
  final DateTime? paidUntil;

  @override
  List<Object?> get props => [
    id,
    studentId,
    planCode,
    period,
    amountPaise,
    currency,
    status,
    createdAt,
    paidAt,
    paidUntil,
  ];
}

/// `GET /parents/me/payments` page.
class PaymentHistoryBatch extends Equatable {
  const PaymentHistoryBatch({required this.items, this.nextBefore});

  final List<PaymentRecord> items;
  final String? nextBefore;

  @override
  List<Object?> get props => [items, nextBefore];
}

/// What the checkout page reported when it redirected to
/// `sahajpath://payment-result?paymentId=…&status=…`. Only a hint: the app always confirms the
/// payment with the server before showing success.
class CheckoutReturn extends Equatable {
  const CheckoutReturn({required this.paymentId, required this.status});

  final String paymentId;

  /// Lower-cased `status` query value ('' when missing).
  final String status;

  static const scheme = 'sahajpath';
  static const host = 'payment-result';

  bool get reportedSuccess =>
      const {'success', 'paid', 'captured', 'ok'}.contains(status);

  bool get reportedCancel =>
      const {'cancelled', 'canceled', 'cancel', 'dismissed'}.contains(status);

  /// True for any `sahajpath://payment-result…` address (valid or not), so the WebView never
  /// tries to load it.
  static bool isResultUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme.toLowerCase() == scheme &&
        uri.host.toLowerCase() == host;
  }

  /// Parses the result address; null when it is not one or has no paymentId.
  static CheckoutReturn? tryParse(String url) {
    if (!isResultUrl(url)) return null;
    final uri = Uri.parse(url);
    final id = uri.queryParameters['paymentId']?.trim() ?? '';
    if (id.isEmpty) return null;
    return CheckoutReturn(
      paymentId: id,
      status: (uri.queryParameters['status'] ?? '').trim().toLowerCase(),
    );
  }

  @override
  List<Object?> get props => [paymentId, status];
}

/// Parent-side payments. Throws `Failure` on error: 503 `PAYMENTS_NOT_CONFIGURED` when the
/// server has no Razorpay keys, 409 `PLAN_NOT_PURCHASABLE`, 404 for another family's child.
abstract interface class PaymentsRepository {
  Future<PaymentPlans> plans(String studentId);

  Future<PaymentOrder> createOrder(
    String studentId, {
    required String planCode,
    required PlanPeriod period,
  });

  Future<PaymentHistoryBatch> history({String? before});
}

const paymentsNotConfiguredCode = 'PAYMENTS_NOT_CONFIGURED';
const planNotPurchasableCode = 'PLAN_NOT_PURCHASABLE';

/// "BASIC" → "Basic"; the option's server name when the code matches one.
String planName(String planCode, [List<PlanOption> options = const []]) {
  for (final o in options) {
    if (o.planCode == planCode && o.name.trim().isNotEmpty) return o.name;
  }
  final words = planCode
      .split(RegExp(r'[_\s]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}');
  return words.join(' ');
}

/// Integer paise → "₹1,23,456" (Indian digit grouping); paise shown only when not whole
/// rupees ("₹99.50").
String formatRupees(int paise) {
  final negative = paise < 0;
  final abs = paise.abs();
  final rupees = (abs ~/ 100).toString();
  final rest = abs % 100;
  String grouped;
  if (rupees.length <= 3) {
    grouped = rupees;
  } else {
    final last3 = rupees.substring(rupees.length - 3);
    var head = rupees.substring(0, rupees.length - 3);
    final parts = <String>[];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) parts.insert(0, head);
    grouped = '${parts.join(',')},$last3';
  }
  final fraction = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';
  return '${negative ? '-' : ''}₹$grouped$fraction';
}
