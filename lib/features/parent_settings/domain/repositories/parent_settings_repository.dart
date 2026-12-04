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

  /// Saves report, notification and study-schedule preferences (`PUT /parents/me/preferences`,
  /// partial) and returns them as stored. Throws `Failure` (400 invalid value, 404 a child that
  /// is not the parent's).
  Future<ParentPreferences> updatePreferences(PreferencesUpdate update);

  Future<PrivacySettings> privacy();

  Future<void> setKeepTutorChats({required bool keep});

  /// Withdraws parental consent. Learning pauses for every child until consent is given again.
  Future<ConsentRecord> withdrawConsent();

  /// Requests deletion of the parent account and all children's data
  /// (`POST /parents/me/deletion-request`). It runs after [deletionGraceDays]; until then the
  /// parent can cancel and `ParentProfile.deletionRequestedAt` is set.
  Future<void> deleteAccount();

  /// Cancels a pending account deletion (`DELETE /parents/me/deletion-request`). Returns
  /// whether a request was pending.
  Future<bool> cancelAccountDeletion();

  /// Requests deletion of one child's data (`POST /students/:id/deletion-request`). Throws
  /// `Failure` (404 a child that is not the parent's).
  Future<ChildDeletion> requestChildDeletion(String studentId);

  /// Cancels a child's pending deletion (`DELETE /students/:id/deletion-request`).
  Future<void> cancelChildDeletion(String studentId);

  /// Child deletion changes made in this app session, by student id: the POST response, or null
  /// after a cancel. They take precedence over the child's `deletionRequestedAt` from
  /// `GET /students`, which may have been read before the change (see [effectiveChildDeletion]).
  Map<String, ChildDeletion?> childDeletions();

  Future<ChildDetails> childDetails(String studentId);
}
