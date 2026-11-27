import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/profile_selection_strings.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/widgets/child_avatar.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/students_cubit.dart';

/// "Who's learning today?" — the family device's profile chooser (parent session).
class ProfilesPage extends StatelessWidget {
  const ProfilesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return IllustratedScaffold(
      illustration: AppAssets.parentChildWave,
      headerColor: AppColors.headerSky,
      headerHeight: height * 0.42,
      illustrationAlignment: const Alignment(0, 0.35),
      trailing: const _AccountMenu(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AccentHeadline([
            ProfileSelectionStrings.titleA,
            ProfileSelectionStrings.titleB,
            ProfileSelectionStrings.titleC,
          ]),
          Gap.xs,
          Text(ProfileSelectionStrings.body, style: AppText.body),
          Gap.lg,
          BlocBuilder<StudentsCubit, StudentsState>(
            builder: (context, state) => switch (state.status) {
              StudentsStatus.loading => const SizedBox(
                height: 150,
                child: LoadingView(layout: SkeletonLayout.grid),
              ),
              // Min height only: a fixed height clipped the icon, message and Retry button.
              StudentsStatus.failure => ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 220),
                child: ErrorView(
                  message: failureMessage(
                    AppLocalizations.of(context),
                    state.failure!,
                  ),
                  onRetry: () => context.read<StudentsCubit>().load(),
                ),
              ),
              StudentsStatus.loaded => _ProfileGrid(students: state.students),
            },
          ),
        ],
      ),
      bottom: SecondaryButton(
        label: ProfileSelectionStrings.parentDashboard,
        leading: const Icon(Icons.insert_chart_outlined_rounded, size: 20),
        onPressed: () => context.go(Routes.parentHome),
      ),
    );
  }
}

/// Three tiles per row: each child, then "Add child".
class _ProfileGrid extends StatelessWidget {
  const _ProfileGrid({required this.students});

  final List<Student> students;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (final student in students)
        _ChildTile(
          student: student,
          // A child without a PIN cannot open their profile yet: the parent sets it first.
          onTap: () => student.hasPin
              ? context.push(Routes.enterPin(student.id), extra: student)
              : context.push(Routes.childProfile(student.id)),
        ),
      _AddChildTile(onTap: () => context.push(Routes.consent)),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.xs;
        final width = (constraints.maxWidth - gap * 2) / 3;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(width: width, height: 140, child: tile),
          ],
        );
      },
    );
  }
}

class _ChildTile extends StatelessWidget {
  const _ChildTile({required this.student, required this.onTap});

  final Student student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${student.name}, ${ProfileSelectionStrings.classLabel(student.grade)}',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ChildAvatar(student: student, size: 56),
            Gap.sm,
            Text(
              student.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelSmall.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              student.hasPin
                  ? ProfileSelectionStrings.classLabel(student.grade)
                  : ProfileSelectionStrings.setPin,
              style: student.hasPin
                  ? AppText.caption
                  : AppText.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top-right sign-out button on the profile chooser (same style as the back button).
class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: Icons.logout_rounded,
      tooltip: AccountActions.signOut,
      foreground: AppColors.danger,
      onPressed: () => AccountActions.confirmSignOut(context),
    );
  }
}

class _AddChildTile extends StatelessWidget {
  const _AddChildTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: ProfileSelectionStrings.addChild,
      excludeSemantics: true,
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: onTap,
            // Scales down instead of overflowing with large system text.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    ),
                    Gap.sm,
                    Text(
                      ProfileSelectionStrings.addChild,
                      style: AppText.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ProfileSelectionStrings.newProfile,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      const Radius.circular(AppRadius.lg),
    );
    final paint = Paint()
      ..color = AppColors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 5), paint);
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
