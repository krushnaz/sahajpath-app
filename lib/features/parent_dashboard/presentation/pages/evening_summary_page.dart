import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';

/// In-app preview of the 8 PM summary. In production this is a push notification
/// (firebase_messaging / local notifications — a later layer); tapping it opens the daily
/// report, which is what "View report" does here.
class EveningSummaryPage extends StatelessWidget {
  const EveningSummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.headerSky,
      body: LoadStateView<EveningSummaryCubit, EveningSummary>(
        skeleton: SkeletonLayout.detail,
        builder: (context, summary) => _Preview(summary: summary),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.summary});

  final EveningSummary summary;

  void _later(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.parentHome);

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('yyyy-MM-dd').format(summary.sentAt);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: MediaQuery.sizeOf(context).height * 0.74,
          child: Image.asset(
            AppAssets.parentChildWave,
            fit: BoxFit.cover,
            alignment: const Alignment(0, 0.9),
            excludeFromSemantics: true,
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Gap.lg,
                Text(
                  ParentDashboardStrings.clock(summary.sentAt),
                  textAlign: TextAlign.center,
                  style: AppText.display.copyWith(
                    fontSize: 80,
                    height: 1,
                    letterSpacing: -1,
                  ),
                ),
                Gap.xs,
                Text(
                  ParentDashboardStrings.dateLong(summary.sentAt),
                  textAlign: TextAlign.center,
                  style: AppText.title.copyWith(fontWeight: FontWeight.w600),
                ),
                Gap.lg,
                Semantics(
                  container: true,
                  label: ParentDashboardStrings.previewNote,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      boxShadow: AppShadows.floating,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrandLogo(width: 20, markOnly: true),
                            Gap.xs,
                            Text(
                              '${ParentDashboardStrings.appName} · ${ParentDashboardStrings.now}',
                              style: AppText.caption.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                        Gap.sm,
                        Text(
                          '${summary.headline} 🌙',
                          style: AppText.label.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary.body,
                          style: AppText.bodySmall.copyWith(fontSize: 15),
                        ),
                        Gap.sm,
                        Row(
                          children: [
                            PillButton(
                              label: ParentDashboardStrings.viewReport,
                              tonal: true,
                              onPressed: () => context.push(
                                summary.reportId != null
                                    ? Routes.storedReport(summary.reportId!)
                                    : '${Routes.dailyReport(date)}?child=${summary.studentId}',
                              ),
                            ),
                            Gap.xs,
                            LinkButton(
                              label: ParentDashboardStrings.later,
                              onPressed: () => _later(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Gap.xs,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: AppShadows.card,
                  ),
                  child: Row(
                    children: [
                      const BrandLogo(width: 20, markOnly: true),
                      Gap.sm,
                      Expanded(
                        child: Text(
                          '${summary.secondaryTitle} ✅',
                          style: AppText.labelSmall.copyWith(fontSize: 15),
                        ),
                      ),
                      Text(
                        summary.secondaryTime,
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
