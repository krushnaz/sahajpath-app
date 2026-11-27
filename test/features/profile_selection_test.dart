import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/bloc/profile_lookup_cubit.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

void main() {
  final list = ListStudents(MockStudentRepository());

  test('finds a child by id', () async {
    final cubit = ProfileLookupCubit(list, DemoStudents.anya.id);
    await cubit.load();
    expect(cubit.state.status, LoadStatus.success);
    expect(cubit.state.data, DemoStudents.anya);
  });

  test('unknown id is a NOT_FOUND failure', () async {
    final cubit = ProfileLookupCubit(list, 'nobody');
    await cubit.load();
    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.failure!.code, 'NOT_FOUND');
  });
}
