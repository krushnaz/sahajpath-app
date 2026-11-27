import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/mock_student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';

/// Registers the student_account feature. Demo data only: there is no profile/badges/
/// notifications API yet. Uses the shared [StudentRepository].
void registerStudentAccountFeature(GetIt sl) {
  // TODO(backend): swap for an API-backed repository when /students/:id/profile exists.
  sl.registerLazySingleton<StudentAccountRepository>(
    () => MockStudentAccountRepository(sl()),
  );
}
