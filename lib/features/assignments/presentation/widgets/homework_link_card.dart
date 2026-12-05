import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';

/// Child app: a fixed way into all homework (to do and done recently), shown on the Practice
/// tab even when nothing is open. Home lists open homework only when there is some.
class HomeworkLinkCard extends StatelessWidget {
  const HomeworkLinkCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(Routes.homework),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AssignmentsStrings.myHomework, style: AppText.label),
                Text(AssignmentsStrings.myHomeworkBody, style: AppText.caption),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}
