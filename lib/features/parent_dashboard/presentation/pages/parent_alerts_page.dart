import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/action_card.dart';

/// Parent app Alerts tab.
class ParentAlertsPage extends StatefulWidget {
  const ParentAlertsPage({super.key});

  @override
  State<ParentAlertsPage> createState() => _ParentAlertsPageState();
}

class _ParentAlertsPageState extends State<ParentAlertsPage> {
  AlertCategory? _filter;

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _act(ParentAlert alert) async {
    // Inbox notifications (Full Step 5): mark read, then open the server's route if known.
    if (alert.route != null || alert.kind == AlertKind.other) {
      unawaited(context.read<ParentAlertsCubit>().markRead(alert.id));
      final target = notificationTarget(alert.route);
      if (target == null) return;
      if (target.push) {
        context.push(target.location);
      } else {
        context.go(target.location);
      }
      return;
    }
    switch (alert.kind) {
      case AlertKind.lowScore:
        context.go(Routes.parentReports);
      case AlertKind.weeklyReport:
        context.push(Routes.weeklyReport(alert.targetId ?? 'w47'));
      case AlertKind.upcomingTest:
        _snack(ParentDashboardStrings.reminderSet);
      case AlertKind.missedDay:
        final l10n = AppLocalizations.of(context);
        final failure = await context.read<ParentAlertsCubit>().remind(
          alert.studentId,
        );
        if (!mounted) return;
        _snack(
          failure == null
              ? ParentDashboardStrings.reminderSent
              : failureMessage(l10n, failure),
        );
      case AlertKind.homework:
      case AlertKind.other:
        // Inbox items only; handled above.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<ParentAlertsCubit, List<ParentAlert>>(
        skeleton: SkeletonLayout.list,
        builder: (context, alerts) {
          final visible = _filter == null
              ? alerts
              : alerts.where((a) => a.category == _filter).toList();
          final unread = alerts.any((a) => !a.read);
          return AppPage(
            header: TabTitle(
              title: ParentDashboardStrings.alerts,
              trailing: unread
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinkButton(
                        label: ParentDashboardStrings.markAllRead,
                        onPressed: context
                            .read<ParentAlertsCubit>()
                            .markAllRead,
                      ),
                    )
                  : null,
            ),
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  SelectChip(
                    label: ParentDashboardStrings.all(alerts.length),
                    dense: true,
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  SelectChip(
                    label: ParentDashboardStrings.study,
                    dense: true,
                    selected: _filter == AlertCategory.study,
                    onTap: () => setState(() => _filter = AlertCategory.study),
                  ),
                  SelectChip(
                    label: ParentDashboardStrings.scores,
                    dense: true,
                    selected: _filter == AlertCategory.scores,
                    onTap: () => setState(() => _filter = AlertCategory.scores),
                  ),
                ],
              ),
              Gap.md,
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: EmptyView(
                    icon: Icons.notifications_none_rounded,
                    title: ParentDashboardStrings.noAlerts,
                    body: ParentDashboardStrings.noAlertsBody,
                  ),
                ),
              for (final alert in visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ActionCard(
                    tone: switch (alert.kind) {
                      AlertKind.lowScore => ActionTone.danger,
                      AlertKind.missedDay => ActionTone.warning,
                      _ => ActionTone.info,
                    },
                    title: alert.title,
                    body: alert.body,
                    timeLabel: alert.timeLabel,
                    actionLabel: alert.actionLabel,
                    unread: !alert.read,
                    onAction: () => _act(alert),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
