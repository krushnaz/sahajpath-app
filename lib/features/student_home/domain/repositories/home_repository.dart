import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';

abstract interface class HomeRepository {
  /// Today's plan, the lesson to resume and subject progress for one child.
  Future<HomeOverview> overview(String studentId);
}
