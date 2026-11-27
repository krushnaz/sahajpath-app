import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';

/// Parent account settings, privacy and data rights. Throws `Failure` on error.
///
/// Consent withdrawal and account deletion are enforced and audited by the backend (DPDP Act):
/// the client only requests them. Deletion finishes server-side within 30 days.
abstract interface class ParentSettingsRepository {
  Future<ParentSettings> settings();

  /// Edits the parent profile (`PATCH /parents/me`). Only non-null fields are sent; an empty
  /// [email] clears it. Throws `Failure` (400 invalid email, 422 `INVALID_LANGUAGE`).
  Future<ParentProfile> updateProfile({
    String? name,
    String? email,
    String? language,
  });

  Future<void> setDailyReport({required bool enabled});

  Future<void> setWeeklyReport({required bool enabled});

  Future<PrivacySettings> privacy();

  Future<void> setKeepTutorChats({required bool keep});

  /// Withdraws parental consent. Learning pauses for every child until consent is given again.
  Future<ConsentRecord> withdrawConsent();

  /// Requests deletion of the parent account and all children's data.
  Future<void> deleteAccount();

  Future<ChildDetails> childDetails(String studentId);
}
