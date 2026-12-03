import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/features/student_profile/data/models/student_model.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/student_avatar.dart';

void main() {
  test('the avatar follows the gender chosen at setup', () {
    expect(
      defaultAvatarAsset(studentId: 's1', gender: Gender.male),
      AppAssets.avatarAarav,
    );
    expect(
      defaultAvatarAsset(studentId: 's1', gender: Gender.female),
      AppAssets.avatarAnya,
    );
    // Prefer not to say / not given: the caller shows the initial.
    expect(defaultAvatarAsset(studentId: 's1', gender: Gender.other), isNull);
    expect(defaultAvatarAsset(studentId: 's1'), isNull);
  });

  test(
    'gender is read from and sent to the backend as MALE / FEMALE / OTHER',
    () {
      final s = StudentModel.fromJson({
        'id': 's1',
        'name': 'Riya',
        'board': 'WBBSE',
        'grade': 6,
        'language': 'bn',
        'gender': 'FEMALE',
      });
      expect(s.gender, Gender.female);
      expect(
        StudentModel.fromJson({
          'id': 's2',
          'name': 'Sam',
          'board': 'CBSE',
          'grade': 6,
          'language': 'en',
          'gender': null,
        }).gender,
        isNull,
      );
      expect(
        StudentModel.newToJson(
          const NewStudent(
            name: 'Riya',
            board: 'WBBSE',
            grade: 6,
            language: 'bn',
            interests: [],
            gender: Gender.other,
          ),
        )['gender'],
        'OTHER',
      );
      expect(
        StudentModel.updateToJson(const StudentUpdate(gender: Gender.male)),
        {'gender': 'MALE'},
      );
    },
  );
}
