import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/student_account_strings.dart';
import 'package:sahajpath_app/features/student_account/presentation/widgets/badge_tile.dart';

/// "Achievements": the next badge to unlock and every badge, earned or locked.
class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadStateView<AchievementsCubit, AchievementsOverview>(
        skeleton: SkeletonLayout.grid,
        builder: (context, data) => AppPage(
          topTint: AppColors.headerCream,
          topTintHeight: 100,
          header: PageHeader(
            title: StudentAccountStrings.achievements,
            subtitle: StudentAccountStrings.badgesEarned(
              data.earnedCount,
              data.totalCount,
            ),
          ),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconTile(
                        icon: Icons.chat_bubble_rounded,
                        size: 24,
                        color: AppColors.primaryBright,
                      ),
                      Gap.xs,
                      Expanded(
                        child: Text(
                          StudentAccountStrings.nextUp(data.nextUpTitle),
                          style: AppText.labelSmall.copyWith(fontSize: 15),
                        ),
                      ),
                      Text(
                        '${data.nextUpCurrent} / ${data.nextUpTarget}',
                        style: AppText.label.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Gap.sm,
                  AppProgressBar(
                    value: data.nextUpCurrent / data.nextUpTarget,
                    height: 8,
                  ),
                  Gap.sm,
                  Text(
                    data.nextUpHint,
                    style: AppText.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Gap.md,
            BadgeGrid(badges: data.badges),
          ],
        ),
      ),
    );
  }
}
