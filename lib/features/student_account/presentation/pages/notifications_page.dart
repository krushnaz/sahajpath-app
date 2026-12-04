import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/student_account_strings.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/action_card.dart';

/// The child's notifications with one action each.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  void _open(BuildContext context, AccountNotification n) {
    unawaited(context.read<AccountNotificationsCubit>().markRead(n.id));
    switch (n.action) {
      case NotificationAction.openRoute:
        // Inbox item (Full Step 5): unknown routes stay on the list.
        final target = notificationTarget(n.route);
        if (target == null) return;
        if (target.push) {
          context.push(target.location);
        } else {
          context.go(target.location);
        }
      case NotificationAction.startTest:
        context.push(Routes.testIntro(n.targetId ?? 'reflection-quiz'));
      case NotificationAction.studyNow:
        context.go(Routes.home);
      case NotificationAction.seeBadge:
        context.push(Routes.achievements);
      case NotificationAction.practise:
        context.go(Routes.practice);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<AccountNotificationsCubit, List<AccountNotification>>(
        skeleton: SkeletonLayout.list,
        builder: (context, items) {
          final unread = items.where((n) => !n.read).length;
          return AppPage(
            header: PageHeader(
              title: StudentAccountStrings.notifications,
              subtitle: StudentAccountStrings.newCount(unread),
              trailing: unread == 0
                  ? null
                  : LinkButton(
                      label: StudentAccountStrings.markAllRead,
                      onPressed: context
                          .read<AccountNotificationsCubit>()
                          .markAllRead,
                    ),
            ),
            children: [
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: EmptyView(
                    icon: Icons.notifications_none_rounded,
                    title: StudentAccountStrings.noNotifications,
                    body: StudentAccountStrings.noNotificationsBody,
                  ),
                ),
              for (final n in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ActionCard(
                    tone: switch (n.kind) {
                      NotificationKind.streak => ActionTone.warning,
                      _ => ActionTone.info,
                    },
                    title: n.title,
                    titleEmoji: n.titleEmoji,
                    body: n.body,
                    timeLabel: n.timeLabel,
                    actionLabel: n.actionLabel,
                    unread: !n.read,
                    onAction: () => _open(context, n),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
