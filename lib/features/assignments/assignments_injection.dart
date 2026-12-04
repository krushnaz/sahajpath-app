import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/assignments/data/assignment_repository_impl.dart';
import 'package:sahajpath_app/features/assignments/data/mock_assignment_repository.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';

/// Registers homework (assignments, Full Step 3): `/students/:id/assignments`, or demo homework
/// kept in memory in mock mode.
void registerAssignmentsFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  sl.registerLazySingleton<AssignmentRepository>(
    useMock
        ? MockAssignmentRepository.new
        : () => AssignmentRepositoryImpl(sl()),
  );
}
