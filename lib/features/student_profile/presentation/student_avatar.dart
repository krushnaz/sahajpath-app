import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// The one rule for a child's default avatar artwork, used by every avatar in the app:
/// - the two demo children keep their own artwork;
/// - otherwise the gender the parent chose at setup: boy → boy avatar, girl → girl avatar;
/// - no gender or "prefer not to say" → null (the caller shows the name's initial).
/// Uploaded profile pictures replace this once the profile media API exists.
String? defaultAvatarAsset({required String studentId, Gender? gender}) {
  if (studentId == DemoStudents.aarav.id) return AppAssets.avatarAarav;
  if (studentId == DemoStudents.anya.id) return AppAssets.avatarAnya;
  return switch (gender) {
    Gender.male => AppAssets.avatarAarav,
    Gender.female => AppAssets.avatarAnya,
    Gender.other || null => null,
  };
}
