import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/student_avatar.dart';

/// A child's avatar: gender-based artwork ([defaultAvatarAsset]); otherwise initials on a tint.
/// Real avatars arrive when the profile API returns an image URL.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.student, this.size = 56});

  final Student student;
  final double size;

  static String? assetFor(Student student) =>
      defaultAvatarAsset(studentId: student.id, gender: student.gender);

  static const _tints = [
    AppColors.headerMint,
    AppColors.headerSky,
    AppColors.headerCream,
  ];

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(student);
    if (asset != null) return AvatarImage(image: asset, size: size);
    final name = student.name.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _tints[name.length % _tints.length],
      ),
      child: Text(
        initial,
        style: AppText.headline.copyWith(
          fontSize: size * 0.42,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
