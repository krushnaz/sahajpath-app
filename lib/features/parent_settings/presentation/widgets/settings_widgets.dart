import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// Grey caps section label above a settings group ("REPORTS", "CHILDREN").
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Overline(text, color: color ?? AppColors.textSubtle),
    );
  }
}

/// Child avatar: the demo artwork for the demo children, initials otherwise.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.student, this.size = 80});

  final Student student;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = switch (student.id) {
      _ when student.id == DemoStudents.aarav.id => AppAssets.avatarAarav,
      _ when student.id == DemoStudents.anya.id => AppAssets.avatarAnya,
      _ => null,
    };
    if (asset != null) return AvatarImage(image: asset, size: size);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        student.name.isEmpty ? '?' : student.name[0].toUpperCase(),
        style: AppText.headline.copyWith(color: AppColors.primary),
      ),
    );
  }
}

/// Snackbar helpers.
void showSettingsMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showComingNext(BuildContext context) =>
    showSettingsMessage(context, ParentSettingsStrings.comingNext);

void showSaveFailure(BuildContext context, Failure? failure) {
  if (failure != null) {
    showSettingsMessage(context, ParentSettingsStrings.saveFailed);
  }
}

/// Awaits a save and shows a message if it failed (and the screen is still open).
Future<void> saveAndReport(BuildContext context, Future<Failure?> save) async {
  final failure = await save;
  if (context.mounted) showSaveFailure(context, failure);
}
