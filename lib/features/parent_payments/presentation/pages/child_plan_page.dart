import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/pages/checkout_webview_page.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_cubits.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';

/// Parent → child → Plan: current plan and paid-until date, and what can be bought (Step 9).
/// Parent-only route (`/parent/...`); children never see prices.
class ChildPlanPage extends StatelessWidget {
  const ChildPlanPage({super.key, this.childName = '', this.openCheckout});

  final String childName;

  /// Overrides the WebView checkout (tests).
  final CheckoutOpener? openCheckout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: PaymentsStrings.planTitle(childName)),
            Expanded(
              child: LoadStateView<ChildPlanCubit, ChildPlanView>(
                builder: (context, view) => _Body(
                  view: view,
                  openCheckout:
                      openCheckout ??
                      (order) => openCheckoutPage(context, order.checkoutUrl!),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.view, required this.openCheckout});

  final ChildPlanView view;
  final CheckoutOpener openCheckout;

  @override
  Widget build(BuildContext context) {
    final plans = view.plans;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        if (plans != null) _CurrentPlanCard(plans: plans),
        if (view.busy) ...[
          Gap.md,
          const LinearProgressIndicator(),
          Gap.xs,
          Text(PaymentsStrings.processing, style: AppText.caption),
        ],
        Gap.md,
        if (!view.canBuy)
          Callout(
            key: const ValueKey('plans-not-available'),
            color: AppColors.surfaceMuted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(PaymentsStrings.notAvailable, style: AppText.labelSmall),
                SizedBox(height: 4),
                Text(PaymentsStrings.notAvailableBody, style: AppText.caption),
              ],
            ),
          )
        else ...[
          if (plans!.demo) ...[
            Callout(
              key: const ValueKey('plans-demo'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Overline(
                    PaymentsStrings.demoBadge,
                    color: AppColors.warningText,
                  ),
                  SizedBox(height: 4),
                  Text(PaymentsStrings.demoBody, style: AppText.caption),
                ],
              ),
            ),
            Gap.sm,
          ],
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Overline(
              PaymentsStrings.options,
              color: AppColors.textSubtle,
            ),
          ),
          SettingsGroup(
            children: [
              for (final option in plans.options)
                SettingsRow(
                  key: ValueKey(
                    'plan-option-${option.planCode}-${option.period.wire}',
                  ),
                  icon: option.planCode == plans.current.planCode
                      ? Icons.autorenew_rounded
                      : Icons.upgrade_rounded,
                  title: PaymentsStrings.optionTitle(option),
                  subtitle: option.planCode == plans.current.planCode
                      ? PaymentsStrings.renew
                      : PaymentsStrings.buy,
                  value:
                      '${formatRupees(option.amountPaise)} '
                      '${PaymentsStrings.perPeriod(option.period)}',
                  onTap: view.busy ? null : () => _buy(context, option),
                ),
            ],
          ),
          Gap.sm,
          Text(PaymentsStrings.extendsNote, style: AppText.caption),
        ],
      ],
    );
  }

  Future<void> _buy(BuildContext context, PlanOption option) async {
    final cubit = context.read<ChildPlanCubit>();
    final outcome = await cubit.buy(option, openCheckout);
    if (!context.mounted) return;
    await showPaymentOutcome(context, outcome);
  }
}

class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.plans});

  final PaymentPlans plans;

  @override
  Widget build(BuildContext context) {
    final until = plans.current.paidUntil;
    final isDefault = plans.current.planCode.toUpperCase() == 'BASIC';
    return AppCard(
      key: const ValueKey('current-plan'),
      color: AppColors.primaryTint,
      borderColor: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Overline(PaymentsStrings.currentPlan, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(plans.currentName, style: AppText.headline),
          const SizedBox(height: 2),
          Text(
            until != null
                ? PaymentsStrings.paidUntil(until)
                : (isDefault
                      ? PaymentsStrings.freePlan
                      : PaymentsStrings.noExpiry),
            style: AppText.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Shows the confirmed result of a purchase.
Future<void> showPaymentOutcome(BuildContext context, PaymentOutcome outcome) {
  final (String? title, String body) = switch (outcome.kind) {
    PaymentOutcomeKind.success => (
      PaymentsStrings.paymentSuccessTitle,
      PaymentsStrings.activeUntil(outcome.planName ?? '', outcome.paidUntil),
    ),
    PaymentOutcomeKind.pending => (null, PaymentsStrings.paymentPending),
    PaymentOutcomeKind.failed => (null, PaymentsStrings.paymentFailed),
    PaymentOutcomeKind.cancelled => (null, PaymentsStrings.paymentCancelled),
    PaymentOutcomeKind.error => (
      null,
      switch (outcome.failure) {
        final f? when isPaymentsNotConfigured(f) =>
          PaymentsStrings.notAvailable,
        final f? when f.code == planNotPurchasableCode =>
          PaymentsStrings.notPurchasable,
        _ => PaymentsStrings.orderFailed,
      },
    ),
  };
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: ValueKey('payment-outcome-${outcome.kind.name}'),
      icon: outcome.kind == PaymentOutcomeKind.success
          ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
          : null,
      title: title == null ? null : Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(PaymentsStrings.ok),
        ),
      ],
    ),
  );
}
