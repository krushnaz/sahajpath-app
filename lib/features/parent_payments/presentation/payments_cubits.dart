import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

/// Opens the checkout page for [order] and returns what it reported, or null when the parent
/// closed it. The page (WebView) is UI, so the cubit gets it as a callback.
typedef CheckoutOpener = Future<CheckoutReturn?> Function(PaymentOrder order);

/// True for the 503 the server sends when it has no Razorpay keys.
bool isPaymentsNotConfigured(Failure f) =>
    f.code == paymentsNotConfiguredCode || f.statusCode == 503;

/// A child's plan and what can be bought. [plans] is null when payments are not configured on
/// the server (503), which hides buying.
class ChildPlanView extends Equatable {
  const ChildPlanView({required this.plans, this.busy = false});

  final PaymentPlans? plans;

  /// An order, checkout or confirmation is in progress.
  final bool busy;

  bool get canBuy => plans != null && plans!.options.isNotEmpty;

  ChildPlanView copyWith({
    PaymentPlans? plans,
    bool? busy,
    bool clear = false,
  }) => ChildPlanView(
    plans: clear ? null : (plans ?? this.plans),
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [plans, busy];
}

enum PaymentOutcomeKind {
  /// The server says PAID.
  success,

  /// The page reported success but the server has not confirmed it yet (webhook pending).
  pending,
  failed,
  cancelled,

  /// The order could not be created (or payments are off).
  error,
}

class PaymentOutcome extends Equatable {
  const PaymentOutcome(
    this.kind, {
    this.planName,
    this.paidUntil,
    this.failure,
    this.paymentId,
  });

  final PaymentOutcomeKind kind;
  final String? planName;
  final DateTime? paidUntil;
  final Failure? failure;
  final String? paymentId;

  @override
  List<Object?> get props => [kind, planName, paidUntil, failure, paymentId];
}

/// Parent → child → "Upgrade / Renew plan".
///
/// Buying: create the order on the server (amount computed there) → open the checkout page →
/// whatever the page reports, read the payment back (`GET /parents/me/payments`) and the plans
/// (`GET /students/:id/payments/plans`) and decide from the server's status only.
class ChildPlanCubit extends LoadCubit<ChildPlanView> {
  ChildPlanCubit(this._repository, this.studentId);

  final PaymentsRepository _repository;
  final String studentId;

  @override
  Future<ChildPlanView> fetch() async {
    try {
      return ChildPlanView(plans: await _repository.plans(studentId));
    } on Failure catch (f) {
      if (isPaymentsNotConfigured(f)) return const ChildPlanView(plans: null);
      rethrow;
    }
  }

  Future<PaymentOutcome> buy(
    PlanOption option,
    CheckoutOpener openCheckout,
  ) async {
    final view = state.data;
    if (view == null || view.busy || !view.canBuy) {
      return const PaymentOutcome(PaymentOutcomeKind.error);
    }
    _emitView(view.copyWith(busy: true));

    final PaymentOrder order;
    try {
      order = await _repository.createOrder(
        studentId,
        planCode: option.planCode,
        period: option.period,
      );
    } on Failure catch (f) {
      _emitView(
        isPaymentsNotConfigured(f)
            ? const ChildPlanView(plans: null)
            : view.copyWith(busy: false),
      );
      return PaymentOutcome(PaymentOutcomeKind.error, failure: f);
    }

    final CheckoutReturn? reported = order.simulated
        ? CheckoutReturn(paymentId: order.paymentId, status: 'success')
        : await openCheckout(order);
    return _confirm(view, order, option, reported);
  }

  Future<PaymentOutcome> _confirm(
    ChildPlanView before,
    PaymentOrder order,
    PlanOption option,
    CheckoutReturn? reported,
  ) async {
    PaymentPlans? plans;
    PaymentRecord? record;
    try {
      // The URL is only a hint; the server's record decides. The order's id is used, never
      // an id from the URL.
      final results = await Future.wait<Object>([
        _repository.plans(studentId),
        _repository.history(),
      ]);
      plans = results[0] as PaymentPlans;
      record = (results[1] as PaymentHistoryBatch).items
          .where((p) => p.id == order.paymentId)
          .firstOrNull;
    } on Failure catch (f) {
      _emitView(before.copyWith(busy: false));
      // Could not check: never claim success; a reported cancel is still a cancel.
      return PaymentOutcome(
        reported == null || reported.reportedCancel
            ? PaymentOutcomeKind.cancelled
            : PaymentOutcomeKind.pending,
        failure: f,
        paymentId: order.paymentId,
      );
    }
    _emitView(ChildPlanView(plans: plans));

    final name = planName(option.planCode, plans.options);
    switch (record?.status) {
      case PaymentStatus.paid:
        return PaymentOutcome(
          PaymentOutcomeKind.success,
          planName: name,
          paidUntil:
              record!.paidUntil ??
              (plans.current.planCode == option.planCode
                  ? plans.current.paidUntil
                  : null),
          paymentId: order.paymentId,
        );
      case PaymentStatus.failed:
        return PaymentOutcome(
          PaymentOutcomeKind.failed,
          planName: name,
          paymentId: order.paymentId,
        );
      case PaymentStatus.created:
      case null:
        final kind = reported == null || reported.reportedCancel
            ? PaymentOutcomeKind.cancelled
            : reported.reportedSuccess
            ? PaymentOutcomeKind.pending
            : PaymentOutcomeKind.failed;
        return PaymentOutcome(kind, planName: name, paymentId: order.paymentId);
    }
  }

  void _emitView(ChildPlanView view) {
    if (!isClosed) emit(LoadState<ChildPlanView>.success(view));
  }
}

/// Payment history with the children's names.
class PaymentHistoryView extends Equatable {
  const PaymentHistoryView({
    required this.items,
    required this.childNames,
    this.nextBefore,
    this.loadingMore = false,
  });

  final List<PaymentRecord> items;
  final Map<String, String> childNames;
  final String? nextBefore;
  final bool loadingMore;

  PaymentHistoryView copyWith({
    List<PaymentRecord>? items,
    String? nextBefore,
    bool clearNext = false,
    bool? loadingMore,
  }) => PaymentHistoryView(
    items: items ?? this.items,
    childNames: childNames,
    nextBefore: clearNext ? null : (nextBefore ?? this.nextBefore),
    loadingMore: loadingMore ?? this.loadingMore,
  );

  @override
  List<Object?> get props => [items, childNames, nextBefore, loadingMore];
}

/// Parent Settings → Payment history (`GET /parents/me/payments`).
class PaymentHistoryCubit extends LoadCubit<PaymentHistoryView> {
  PaymentHistoryCubit(this._repository, this._listStudents);

  final PaymentsRepository _repository;
  final ListStudents _listStudents;

  @override
  Future<PaymentHistoryView> fetch() async {
    final batch = await _repository.history();
    var names = const <String, String>{};
    try {
      names = {for (final s in await _listStudents()) s.id: s.name};
    } on Failure {
      // Names are a nicety; the history still shows without them.
    }
    return PaymentHistoryView(
      items: batch.items,
      childNames: names,
      nextBefore: batch.nextBefore,
    );
  }

  /// Loads the next (older) page; returns the failure to show, or null.
  Future<Failure?> loadMore() async {
    final view = state.data;
    final before = view?.nextBefore;
    if (view == null || before == null || view.loadingMore) return null;
    _emit(view.copyWith(loadingMore: true));
    try {
      final batch = await _repository.history(before: before);
      _emit(
        view.copyWith(
          items: [...view.items, ...batch.items],
          nextBefore: batch.nextBefore,
          clearNext: batch.nextBefore == null,
          loadingMore: false,
        ),
      );
      return null;
    } on Failure catch (f) {
      _emit(view.copyWith(loadingMore: false));
      return f;
    }
  }

  void _emit(PaymentHistoryView view) {
    if (!isClosed) emit(LoadState<PaymentHistoryView>.success(view));
  }
}
