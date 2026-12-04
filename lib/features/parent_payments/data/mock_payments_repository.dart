import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';

/// Demo payments (USE_MOCK_DATA=true). Sample prices only, clearly marked as demo on screen
/// ([PaymentPlans.demo]); orders are [PaymentOrder.simulated] and succeed at once without any
/// checkout page or real money. Real prices are set by staff on the server.
class MockPaymentsRepository implements PaymentsRepository {
  MockPaymentsRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Sample prices in paise (not real prices).
  static const demoOptions = [
    PlanOption(
      planCode: 'SMART',
      name: 'Smart',
      period: PlanPeriod.monthly,
      amountPaise: 49900,
    ),
    PlanOption(
      planCode: 'SMART',
      name: 'Smart',
      period: PlanPeriod.yearly,
      amountPaise: 499900,
    ),
  ];

  final _current = <String, CurrentPlan>{};
  final _payments = <PaymentRecord>[];
  var _seq = 0;

  @override
  Future<PaymentPlans> plans(String studentId) async => PaymentPlans(
    current: _current[studentId] ?? const CurrentPlan(planCode: 'BASIC'),
    options: demoOptions,
    demo: true,
  );

  @override
  Future<PaymentOrder> createOrder(
    String studentId, {
    required String planCode,
    required PlanPeriod period,
  }) async {
    final option = demoOptions.firstWhere(
      (o) => o.planCode == planCode && o.period == period,
    );
    final now = _now();
    final current = _current[studentId];
    // Same plan extends from the current paid-until date; a different plan starts now.
    final from =
        current != null &&
            current.planCode == planCode &&
            current.paidUntil != null &&
            current.paidUntil!.isAfter(now)
        ? current.paidUntil!
        : now;
    final months = period == PlanPeriod.monthly ? 1 : 12;
    final until = DateTime(from.year, from.month + months, from.day, 23, 59);
    final id = 'pay_demo_${++_seq}';
    _current[studentId] = CurrentPlan(planCode: planCode, paidUntil: until);
    _payments.insert(
      0,
      PaymentRecord(
        id: id,
        studentId: studentId,
        planCode: planCode,
        period: period,
        amountPaise: option.amountPaise,
        currency: 'INR',
        status: PaymentStatus.paid,
        createdAt: now,
        paidAt: now,
        paidUntil: until,
      ),
    );
    return PaymentOrder(
      paymentId: id,
      razorpayOrderId: 'order_demo_$_seq',
      amountPaise: option.amountPaise,
      currency: 'INR',
      keyId: '',
      checkoutUrl: null,
      simulated: true,
    );
  }

  @override
  Future<PaymentHistoryBatch> history({String? before}) async =>
      PaymentHistoryBatch(items: List.unmodifiable(_payments));
}
