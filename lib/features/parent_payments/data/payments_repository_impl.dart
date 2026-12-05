import 'package:sahajpath_app/core/network/server_url.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';

/// Payments against the backend (docs/API_DOCUMENTATION.md, "Step 9 — payments with Razorpay"):
///   GET  /students/:id/payments/plans  -> { current: { planCode, paidUntil|null },
///                                           options: [{ planCode, name, period, amountPaise }] }
///   POST /students/:id/payments/orders  body { planCode, period }
///        -> { paymentId, razorpayOrderId, amountPaise, currency, keyId, checkoutUrl }
///   GET  /parents/me/payments?before=   -> { items: [PaymentView], nextBefore }
///
/// The app never calls `/payments/:id/verify`: the checkout page served by the API does that,
/// and the app confirms the outcome by reading the payment back. No Razorpay secret is in the
/// app (`keyId` is the public key).
class PaymentsRepositoryImpl implements PaymentsRepository {
  PaymentsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<PaymentPlans> plans(String studentId) async => parsePlans(
    await _api.get(
      '/students/${Uri.encodeComponent(studentId)}/payments/plans',
    ),
  );

  @override
  Future<PaymentOrder> createOrder(
    String studentId, {
    required String planCode,
    required PlanPeriod period,
  }) async => parseOrder(
    await _api.post(
      '/students/${Uri.encodeComponent(studentId)}/payments/orders',
      body: {'planCode': planCode, 'period': period.wire},
    ),
  );

  @override
  Future<PaymentHistoryBatch> history({String? before}) async => parseHistory(
    await _api.get(
      '/parents/me/payments',
      query: {if (before != null && before.isNotEmpty) 'before': before},
    ),
  );

  /// Public for tests. Options with an unknown period or a non-positive amount are dropped
  /// (they cannot be bought).
  static PaymentPlans parsePlans(Object? body) {
    final data = Json.map(body, 'payment plans');
    final current = Json.map(data['current'], 'current plan');
    return PaymentPlans(
      current: CurrentPlan(
        planCode: Json.str(current, 'planCode'),
        paidUntil: Json.date(current, 'paidUntil')?.toLocal(),
      ),
      options: [
        for (final o in Json.list(data['options'], 'plan options'))
          if (PlanPeriod.fromWire(Json.strOrNull(o, 'period'))
              case final period?
              when (Json.intOrNull(o, 'amountPaise') ?? 0) > 0 &&
                  Json.strOrNull(o, 'planCode') != null)
            PlanOption(
              planCode: Json.str(o, 'planCode'),
              name:
                  Json.strOrNull(o, 'name') ??
                  planName(Json.str(o, 'planCode')),
              period: period,
              amountPaise: Json.integer(o, 'amountPaise'),
            ),
      ],
    );
  }

  /// Public for tests. A missing or non-http(s) `checkoutUrl` is an error: there is nothing
  /// safe to open.
  static PaymentOrder parseOrder(Object? body) {
    final data = Json.map(body, 'payment order');
    final url = Uri.tryParse(Json.str(data, 'checkoutUrl'));
    if (url == null || !(url.isScheme('https') || url.isScheme('http'))) {
      throw const Failure.unknown('Malformed response (checkoutUrl).');
    }
    return PaymentOrder(
      paymentId: Json.str(data, 'paymentId'),
      razorpayOrderId: Json.strOrNull(data, 'razorpayOrderId') ?? '',
      amountPaise: Json.integer(data, 'amountPaise'),
      currency: Json.strOrNull(data, 'currency') ?? 'INR',
      keyId: Json.strOrNull(data, 'keyId') ?? '',
      checkoutUrl: onApiServer(url),
    );
  }

  /// Public for tests.
  static PaymentRecord parsePayment(Map<String, dynamic> p) => PaymentRecord(
    id: Json.str(p, 'id'),
    studentId: Json.strOrNull(p, 'studentId') ?? '',
    planCode: Json.strOrNull(p, 'planCode') ?? '',
    period: PlanPeriod.fromWire(Json.strOrNull(p, 'period')),
    amountPaise: Json.integer(p, 'amountPaise', 0),
    currency: Json.strOrNull(p, 'currency') ?? 'INR',
    status: PaymentStatus.fromWire(Json.strOrNull(p, 'status')),
    createdAt: Json.date(p, 'createdAt')?.toLocal(),
    paidAt: Json.date(p, 'paidAt')?.toLocal(),
    paidUntil: Json.date(p, 'paidUntil')?.toLocal(),
  );

  /// Public for tests.
  static PaymentHistoryBatch parseHistory(Object? body) {
    final data = Json.map(body, 'payments');
    final next = data['nextBefore'];
    return PaymentHistoryBatch(
      items: [
        for (final p in Json.list(data['items'], 'payments')) parsePayment(p),
      ],
      nextBefore: next == null ? null : '$next',
    );
  }
}
