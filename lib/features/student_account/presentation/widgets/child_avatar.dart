import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/student_avatar.dart';

/// Child avatar: gender-based artwork ([defaultAvatarAsset]), otherwise the name's first letter.
/// Real avatars arrive with the profile media API.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.studentId,
    required this.name,
    this.size = 44,
    this.ringColor,
    this.gender,
  });

  final String studentId;

  /// Picks the boy/girl artwork; null shows the initial.
  final Gender? gender;
  final String name;
  final double size;
  final Color? ringColor;

  static String? assetFor(String studentId, {Gender? gender}) =>
      defaultAvatarAsset(studentId: studentId, gender: gender);

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(studentId, gender: gender);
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
