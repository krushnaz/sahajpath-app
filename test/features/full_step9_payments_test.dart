import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/parent_payments/data/mock_payments_repository.dart';
import 'package:sahajpath_app/features/parent_payments/data/payments_repository_impl.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/checkout_navigation.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/pages/child_plan_page.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_cubits.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

import '../support/fake_http.dart';

/// Step 9 in the app: plans, Razorpay checkout result and payment history
/// (docs/API_DOCUMENTATION.md, "Step 9 — payments with Razorpay").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  const plansBody = {
    'current': {'planCode': 'BASIC', 'paidUntil': null},
    'options': [
      {
        'planCode': 'SMART',
        'name': 'Smart',
        'period': 'MONTHLY',
        'amountPaise': 49900,
      },
      {
        'planCode': 'SMART',
        'name': 'Smart',
        'period': 'YEARLY',
        'amountPaise': 499900,
      },
      // Not buyable: unknown period / no price.
      {
        'planCode': 'SMART',
        'name': 'Smart',
        'period': 'WEEKLY',
        'amountPaise': 1,
      },
      {'planCode': 'PRO', 'name': 'Pro', 'period': 'MONTHLY', 'amountPaise': 0},
    ],
  };

  Map<String, Object?> payment(String status, {String id = 'pay_1'}) => {
    'id': id,
    'studentId': 'stu_aarav',
    'planCode': 'SMART',
    'period': 'MONTHLY',
    'amountPaise': 49900,
    'currency': 'INR',
    'status': status,
    'razorpayOrderId': 'order_1',
    'razorpayPaymentId': status == 'PAID' ? 'rzp_pay_1' : null,
    'paidAt': status == 'PAID' ? '2026-12-04T10:00:00.000Z' : null,
    'paidUntil': status == 'PAID' ? '2027-01-04T18:29:59.999Z' : null,
    'createdAt': '2026-12-04T09:59:00.000Z',
  };

  const notConfigured = (
    status: 503,
    body: {
      'code': 'PAYMENTS_NOT_CONFIGURED',
      'message': 'Payments are not configured.',
    },
  );

  group('formatting', () {
    test('rupees from paise with Indian grouping', () {
      expect(formatRupees(0), '₹0');
      expect(formatRupees(49900), '₹499');
      expect(formatRupees(499900), '₹4,999');
      expect(formatRupees(12345600), '₹1,23,456');
      expect(formatRupees(1234567890), '₹1,23,45,678.90');
      expect(formatRupees(9950), '₹99.50');
      expect(formatRupees(105), '₹1.05');
    });

    test('plan names', () {
      expect(planName('BASIC'), 'Basic');
      expect(planName('SMART_PLUS'), 'Smart Plus');
      expect(
        planName('SMART', const [
          PlanOption(
            planCode: 'SMART',
            name: 'Smart (Class 6-8)',
            period: PlanPeriod.monthly,
            amountPaise: 1,
          ),
        ]),
        'Smart (Class 6-8)',
      );
      expect(
        PaymentsStrings.activeUntil('Smart', DateTime(2027, 1, 4)),
        'Smart plan active until 4 Jan 2027',
      );
    });
  });

  group('parsing', () {
    test('plans: current plan and buyable options only', () {
      final plans = PaymentsRepositoryImpl.parsePlans(plansBody);
      expect(plans.current, const CurrentPlan(planCode: 'BASIC'));
      expect(plans.options, hasLength(2));
      expect(plans.options.first.period, PlanPeriod.monthly);
      expect(plans.options.last.amountPaise, 499900);
      expect(plans.currentName, 'Basic');

      final paid = PaymentsRepositoryImpl.parsePlans({
        'current': {
          'planCode': 'SMART',
          'paidUntil': '2027-01-04T18:29:59.999Z',
        },
        'options': [],
      });
      expect(
        paid.current.paidUntil,
        DateTime.utc(2027, 1, 4, 18, 29, 59, 999).toLocal(),
      );
      expect(paid.options, isEmpty);
    });

    test('plans: malformed body is a Failure', () {
      expect(
        () => PaymentsRepositoryImpl.parsePlans({'options': []}),
        throwsA(isA<Failure>()),
      );
    });

    test('order: needs an http(s) checkoutUrl', () {
      final order = PaymentsRepositoryImpl.parseOrder({
        'paymentId': 'pay_1',
        'razorpayOrderId': 'order_1',
        'amountPaise': 49900,
        'currency': 'INR',
        'keyId': 'rzp_test_x',
        'checkoutUrl': 'https://api.example.com/api/v1/pay/pay_1?t=abc',
      });
      expect(order.paymentId, 'pay_1');
      expect(order.checkoutUrl!.path, '/api/v1/pay/pay_1');
      expect(order.simulated, isFalse);
      expect(
        () => PaymentsRepositoryImpl.parseOrder({
          'paymentId': 'pay_1',
          'amountPaise': 1,
          'checkoutUrl': 'javascript:alert(1)',
        }),
        throwsA(isA<Failure>()),
      );
    });

    test('payment view and history page', () {
      final history = PaymentsRepositoryImpl.parseHistory({
        'items': [payment('PAID'), payment('FAILED', id: 'pay_2')],
        'nextBefore': '2026-12-01T00:00:00.000Z',
      });
      expect(history.items, hasLength(2));
      final p = history.items.first;
      expect(p.status, PaymentStatus.paid);
      expect(p.period, PlanPeriod.monthly);
      expect(p.amountPaise, 49900);
      expect(p.paidUntil, isNotNull);
      expect(history.items.last.status, PaymentStatus.failed);
      expect(history.nextBefore, '2026-12-01T00:00:00.000Z');
      // Unknown status is never read as paid.
      expect(PaymentStatus.fromWire('WHATEVER'), PaymentStatus.created);
    });
  });

  group('result URL', () {
    test('parses sahajpath://payment-result', () {
      final r = CheckoutReturn.tryParse(
        'sahajpath://payment-result?paymentId=pay_1&status=SUCCESS',
      )!;
      expect(r.paymentId, 'pay_1');
      expect(r.reportedSuccess, isTrue);
      expect(
        CheckoutReturn.tryParse(
          'sahajpath://payment-result?paymentId=pay_1&status=cancelled',
        )!.reportedCancel,
        isTrue,
      );
      expect(
        CheckoutReturn.tryParse('sahajpath://payment-result?status=success'),
        isNull,
      );
      expect(
        CheckoutReturn.tryParse('https://x/payment-result?paymentId=p'),
        isNull,
      );
      expect(CheckoutReturn.isResultUrl('sahajpath://payment-result'), isTrue);
    });

    test('checkout navigation policy', () {
      final page = Uri.parse('http://127.0.0.1:4000/api/v1/pay/pay_1?t=x');
      CheckoutNavKind kind(String url) => checkoutNavigation(url, page).kind;
      expect(
        kind('sahajpath://payment-result?paymentId=pay_1&status=success'),
        CheckoutNavKind.result,
      );
      expect(
        checkoutNavigation(
          'sahajpath://payment-result?paymentId=pay_1&status=success',
          page,
        ).result!.paymentId,
        'pay_1',
      );
      expect(
        kind('https://api.razorpay.com/v1/checkout'),
        CheckoutNavKind.allow,
      );
      expect(kind('https://acs.somebank.in/3ds'), CheckoutNavKind.allow);
      expect(kind('http://127.0.0.1:4000/api/v1/pay/x'), CheckoutNavKind.allow);
      expect(kind('http://evil.example.com/'), CheckoutNavKind.block);
      expect(kind('upi://pay?pa=x@upi&am=1'), CheckoutNavKind.external);
      expect(
        kind('intent://pay?pa=x#Intent;scheme=upi;package=a.b;end'),
        CheckoutNavKind.external,
      );
      expect(kind('tez://upi/pay?pa=x'), CheckoutNavKind.external);
      expect(kind('phonepe://pay?pa=x'), CheckoutNavKind.external);
      expect(kind('paytmmp://pay?pa=x'), CheckoutNavKind.external);
      expect(kind('javascript:alert(1)'), CheckoutNavKind.block);
      expect(kind('file:///data/x'), CheckoutNavKind.block);
      expect(kind('market://details?id=x'), CheckoutNavKind.block);
    });
  });

  group('repository', () {
    test('plans, order and history requests', () async {
      final adapter = FakeHttpAdapter({
        'GET /students/stu_aarav/payments/plans': (_) =>
            (status: 200, body: plansBody),
        'POST /students/stu_aarav/payments/orders': (o) => (
          status: 201,
          body: {
            'paymentId': 'pay_1',
            'razorpayOrderId': 'order_1',
            'amountPaise': 49900,
            'currency': 'INR',
            'keyId': 'rzp_test_x',
            'checkoutUrl': 'http://test/api/v1/pay/pay_1?t=abc',
          },
        ),
        'GET /parents/me/payments': (_) => (
          status: 200,
          body: {
            'items': [payment('PAID')],
            'nextBefore': null,
          },
        ),
      });
      final repo = PaymentsRepositoryImpl(client(adapter));
      expect((await repo.plans('stu_aarav')).options, hasLength(2));
      final order = await repo.createOrder(
        'stu_aarav',
        planCode: 'SMART',
        period: PlanPeriod.yearly,
      );
      expect(order.paymentId, 'pay_1');
      final post = adapter.requests[1];
      expect(post.data, {'planCode': 'SMART', 'period': 'YEARLY'});
      await repo.history(before: '2026-12-01T00:00:00.000Z');
      expect(
        adapter.requests.last.queryParameters['before'],
        '2026-12-01T00:00:00.000Z',
      );
    });

    test(
      '503 PAYMENTS_NOT_CONFIGURED is a Failure; the cubit hides buying',
      () async {
        final adapter = FakeHttpAdapter({
          'GET /students/stu_aarav/payments/plans': (_) => notConfigured,
        });
        final repo = PaymentsRepositoryImpl(client(adapter));
        await expectLater(
          repo.plans('stu_aarav'),
          throwsA(
            isA<Failure>()
                .having((f) => f.code, 'code', paymentsNotConfiguredCode)
                .having((f) => f.statusCode, 'status', 503),
          ),
        );
        final cubit = ChildPlanCubit(repo, 'stu_aarav');
        await cubit.load();
        expect(cubit.state.status, LoadStatus.success);
        expect(cubit.state.data!.plans, isNull);
        expect(cubit.state.data!.canBuy, isFalse);
      },
    );

    test('another error still shows the error state', () async {
      final adapter = FakeHttpAdapter({
        'GET /students/stu_x/payments/plans': (_) =>
            (status: 404, body: {'code': 'NOT_FOUND', 'message': 'nope'}),
      });
      final cubit = ChildPlanCubit(
        PaymentsRepositoryImpl(client(adapter)),
        'stu_x',
      );
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
    });
  });

  group('buy flow (order → checkout → confirm with server)', () {
    const smartMonthly = PlanOption(
      planCode: 'SMART',
      name: 'Smart',
      period: PlanPeriod.monthly,
      amountPaise: 49900,
    );

    /// Server where the payment's status after checkout is [statusAfter].
    (FakeHttpAdapter, ChildPlanCubit) setup(String statusAfter) {
      var ordered = false;
      final adapter = FakeHttpAdapter({
        'GET /students/stu_aarav/payments/plans': (_) => (
          status: 200,
          body: ordered && statusAfter == 'PAID'
              ? {
                  'current': {
                    'planCode': 'SMART',
                    'paidUntil': '2027-01-04T18:29:59.999Z',
                  },
                  'options': plansBody['options'],
                }
              : plansBody,
        ),
        'POST /students/stu_aarav/payments/orders': (_) {
          ordered = true;
          return (
            status: 201,
            body: {
              'paymentId': 'pay_1',
              'razorpayOrderId': 'order_1',
              'amountPaise': 49900,
              'currency': 'INR',
              'keyId': 'rzp_test_x',
              'checkoutUrl': 'http://test/api/v1/pay/pay_1?t=abc',
            },
          );
        },
        'GET /parents/me/payments': (_) => (
          status: 200,
          body: {
            'items': [payment(statusAfter)],
            'nextBefore': null,
          },
        ),
      });
      return (
        adapter,
        ChildPlanCubit(PaymentsRepositoryImpl(client(adapter)), 'stu_aarav'),
      );
    }

    test(
      'PAID on the server → success with paid-until; plans refreshed',
      () async {
        final (adapter, cubit) = setup('PAID');
        await cubit.load();
        PaymentOrder? opened;
        final outcome = await cubit.buy(smartMonthly, (order) async {
          opened = order;
          return CheckoutReturn.tryParse(
            'sahajpath://payment-result?paymentId=pay_1&status=success',
          );
        });
        expect(
          opened!.checkoutUrl.toString(),
          'http://test/api/v1/pay/pay_1?t=abc',
        );
        expect(outcome.kind, PaymentOutcomeKind.success);
        expect(outcome.planName, 'Smart');
        expect(
          outcome.paidUntil,
          DateTime.utc(2027, 1, 4, 18, 29, 59, 999).toLocal(),
        );
        expect(cubit.state.data!.plans!.current.planCode, 'SMART');
        expect(cubit.state.data!.busy, isFalse);
        // Confirmed by reading back, never by calling verify from the app.
        final paths = adapter.requests.map((r) => '${r.method} ${r.path}');
        expect(paths, contains('GET /parents/me/payments'));
        expect(paths.where((p) => p.contains('/verify')), isEmpty);
      },
    );

    test(
      'URL says success but server says CREATED → pending, not success',
      () async {
        final (_, cubit) = setup('CREATED');
        await cubit.load();
        final outcome = await cubit.buy(
          smartMonthly,
          (_) async =>
              const CheckoutReturn(paymentId: 'pay_1', status: 'success'),
        );
        expect(outcome.kind, PaymentOutcomeKind.pending);
        expect(cubit.state.data!.plans!.current.planCode, 'BASIC');
      },
    );

    test(
      'URL claims success for another payment id → still uses the order id',
      () async {
        final (_, cubit) = setup('FAILED');
        await cubit.load();
        final outcome = await cubit.buy(
          smartMonthly,
          (_) async =>
              const CheckoutReturn(paymentId: 'pay_other', status: 'success'),
        );
        expect(outcome.kind, PaymentOutcomeKind.failed);
      },
    );

    test('closed without a result → cancelled', () async {
      final (_, cubit) = setup('CREATED');
      await cubit.load();
      final outcome = await cubit.buy(smartMonthly, (_) async => null);
      expect(outcome.kind, PaymentOutcomeKind.cancelled);
    });

    test(
      'order 409 PLAN_NOT_PURCHASABLE → error, checkout never opened',
      () async {
        final adapter = FakeHttpAdapter({
          'GET /students/stu_aarav/payments/plans': (_) =>
              (status: 200, body: plansBody),
          'POST /students/stu_aarav/payments/orders': (_) => (
            status: 409,
            body: {'code': 'PLAN_NOT_PURCHASABLE', 'message': 'no'},
          ),
        });
        final cubit = ChildPlanCubit(
          PaymentsRepositoryImpl(client(adapter)),
          'stu_aarav',
        );
        await cubit.load();
        var opened = false;
        final outcome = await cubit.buy(smartMonthly, (_) async {
          opened = true;
          return null;
        });
        expect(opened, isFalse);
        expect(outcome.kind, PaymentOutcomeKind.error);
        expect(outcome.failure!.code, planNotPurchasableCode);
        expect(cubit.state.data!.busy, isFalse);
        expect(cubit.state.data!.canBuy, isTrue);
      },
    );

    test('order 503 → buying hidden', () async {
      final adapter = FakeHttpAdapter({
        'GET /students/stu_aarav/payments/plans': (_) =>
            (status: 200, body: plansBody),
        'POST /students/stu_aarav/payments/orders': (_) => notConfigured,
      });
      final cubit = ChildPlanCubit(
        PaymentsRepositoryImpl(client(adapter)),
        'stu_aarav',
      );
      await cubit.load();
      final outcome = await cubit.buy(smartMonthly, (_) async => null);
      expect(outcome.kind, PaymentOutcomeKind.error);
      expect(cubit.state.data!.canBuy, isFalse);
    });

    test('mock mode: simulated success without a checkout page', () async {
      final repo = MockPaymentsRepository(now: () => DateTime(2026, 12, 4, 10));
      final cubit = ChildPlanCubit(repo, DemoStudents.aarav.id);
      await cubit.load();
      expect(cubit.state.data!.plans!.demo, isTrue);
      final outcome = await cubit.buy(
        MockPaymentsRepository.demoOptions.first,
        (_) async => fail('no WebView in mock mode'),
      );
      expect(outcome.kind, PaymentOutcomeKind.success);
      expect(outcome.paidUntil, DateTime(2027, 1, 4, 23, 59));
      // Renewing the same plan extends from the paid-until date.
      final again = await cubit.buy(
        MockPaymentsRepository.demoOptions.first,
        (_) async => null,
      );
      expect(again.paidUntil, DateTime(2027, 2, 4, 23, 59));
      final history = await PaymentHistoryCubit(
        repo,
        ListStudents(MockStudentRepository()),
      ).fetch();
      expect(history.items, hasLength(2));
      expect(history.childNames[DemoStudents.aarav.id], 'Aarav');
    });
  });

  test('history cubit pages with nextBefore', () async {
    final adapter = FakeHttpAdapter({
      'GET /parents/me/payments': (o) => o.queryParameters['before'] == null
          ? (
              status: 200,
              body: {
                'items': [payment('PAID')],
                'nextBefore': 'cursor1',
              },
            )
          : (
              status: 200,
              body: {
                'items': [payment('FAILED', id: 'pay_0')],
                'nextBefore': null,
              },
            ),
    });
    final cubit = PaymentHistoryCubit(
      PaymentsRepositoryImpl(client(adapter)),
      ListStudents(MockStudentRepository()),
    );
    await cubit.load();
    expect(cubit.state.data!.nextBefore, 'cursor1');
    expect(await cubit.loadMore(), isNull);
    expect(cubit.state.data!.items.map((p) => p.id), ['pay_1', 'pay_0']);
    expect(cubit.state.data!.nextBefore, isNull);
  });

  test('routes are parent-only', () {
    expect(
      Routes.matchesPrefix(
        Routes.childPlan('stu_aarav'),
        Routes.parentOnlyPrefixes,
      ),
      isTrue,
    );
    expect(
      Routes.matchesPrefix(Routes.paymentHistory, Routes.parentOnlyPrefixes),
      isTrue,
    );
  });

  Widget app(Widget child, ChildPlanCubit cubit) => BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );

  testWidgets('plan page: demo prices, buy, success message', (tester) async {
    final cubit = ChildPlanCubit(
      MockPaymentsRepository(now: () => DateTime(2026, 12, 4, 10)),
      DemoStudents.aarav.id,
    );
    await tester.runAsync(cubit.load);
    await tester.pumpWidget(
      app(const ChildPlanPage(childName: 'Aarav'), cubit),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('plans-demo')), findsOneWidget);
    expect(find.text('₹499 / month'), findsOneWidget);
    expect(find.text('₹4,999 / year'), findsOneWidget);
    expect(find.text(PaymentsStrings.freePlan), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan-option-SMART-MONTHLY')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('payment-outcome-success')),
      findsOneWidget,
    );
    expect(find.text('Smart plan active until 4 Jan 2027'), findsOneWidget);
  });

  testWidgets('plan page: payments off → not available', (tester) async {
    final adapter = FakeHttpAdapter({
      'GET /students/stu_aarav/payments/plans': (_) => notConfigured,
    });
    final cubit = ChildPlanCubit(
      PaymentsRepositoryImpl(client(adapter)),
      'stu_aarav',
    );
    await tester.runAsync(cubit.load);
    await tester.pumpWidget(
      app(const ChildPlanPage(childName: 'Aarav'), cubit),
    );
    await tester.pump();
    expect(find.text(PaymentsStrings.notAvailable), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });
}
