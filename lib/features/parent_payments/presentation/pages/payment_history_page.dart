import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_cubits.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_strings.dart';

/// Parent Settings → Payment history (`GET /parents/me/payments`).
class PaymentHistoryScreen extends StatelessWidget {
  const PaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: PaymentsStrings.paymentHistory),
            Expanded(
              child: LoadStateView<PaymentHistoryCubit, PaymentHistoryView>(
                builder: (context, view) => view.items.isEmpty
                    ? Center(
                        child: Text(
                          PaymentsStrings.historyEmpty,
                          key: const ValueKey('payments-empty'),
                          style: AppText.bodySmall,
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.xl,
                        ),
                        children: [
                          for (final p in view.items) ...[
                            _PaymentTile(
                              payment: p,
                              child: view.childNames[p.studentId] ?? '',
                            ),
                            Gap.sm,
                          ],
                          if (view.nextBefore != null)
                            Center(
                              child: view.loadingMore
                                  ? const CircularProgressIndicator()
                                  : TextButton(
                                      key: const ValueKey('payments-more'),
                                      onPressed: () => _more(context),
                                      child: const Text(
                                        PaymentsStrings.showOlder,
                                      ),
                                    ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context) async {
    final failure = await context.read<PaymentHistoryCubit>().loadMore();
    if (failure != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(PaymentsStrings.loadMoreFailed)),
      );
    }
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment, required this.child});

  final PaymentRecord payment;
  final String child;

  @override
  Widget build(BuildContext context) {
    final (Color color, Color tint) = switch (payment.status) {
      PaymentStatus.paid => (AppColors.success, AppColors.successTint),
      PaymentStatus.failed => (AppColors.danger, AppColors.dangerTint),
      PaymentStatus.created => (AppColors.textSubtle, AppColors.surfaceMuted),
    };
    return AppCard(
      key: ValueKey('payment-${payment.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${planName(payment.planCode)} plan',
                  style: AppText.labelSmall,
                ),
              ),
              Text(
                formatRupees(payment.amountPaise),
                style: AppText.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            PaymentsStrings.historyLine(payment, child),
            style: AppText.caption,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  PaymentsStrings.status(payment.status),
                  style: AppText.caption.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (payment.status == PaymentStatus.paid &&
                  payment.paidUntil != null) ...[
                Gap.sm,
                Expanded(
                  child: Text(
                    PaymentsStrings.paidUntil(payment.paidUntil!),
                    style: AppText.caption,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
