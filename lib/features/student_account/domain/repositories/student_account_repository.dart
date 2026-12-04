import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';

/// The child's own profile area. Every call is scoped to [studentId]; the backend must reject
/// ids that do not belong to the signed-in account.
abstract interface class StudentAccountRepository {
  Future<AccountProfile> profile(String studentId);
  Future<void> setTutorVoice(String studentId, {required bool enabled});
  Future<AchievementsOverview> achievements(String studentId);
  Future<InterestsSettings> interests(String studentId);
  Future<void> saveInterests(String studentId, InterestsSettings settings);

  /// The signed-in child's inbox, newest first (real: `GET /me/notifications`, first 50).
  Future<List<AccountNotification>> notifications(String studentId);
  Future<void> markAllNotificationsRead(String studentId);

  /// Marks one notification read (when the child opens it).
  Future<void> markNotificationRead(String studentId, String id);
}
