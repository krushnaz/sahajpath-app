import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';

/// Child avatar: demo artwork for the demo children, otherwise the first letter of the name.
/// Real avatars arrive with the profile media API.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.studentId,
    required this.name,
    this.size = 44,
    this.ringColor,
  });

  final String studentId;
  final String name;
  final double size;
  final Color? ringColor;

  static String? assetFor(String studentId) => switch (studentId) {
    _ when studentId == DemoStudents.aarav.id => AppAssets.avatarAarav,
    _ when studentId == DemoStudents.anya.id => AppAssets.avatarAnya,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(studentId);
    if (asset != null) {
      return AvatarImage(image: asset, size: size, ringColor: ringColor);
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: AppText.title.copyWith(
          color: AppColors.primary,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}
