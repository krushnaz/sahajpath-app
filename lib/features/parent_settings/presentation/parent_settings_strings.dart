import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';

/// English copy for parent settings and privacy, verbatim from the approved design.
abstract final class ParentSettingsStrings {
  static const editProfile = 'Edit profile';
  static const editYourProfile = 'Your profile';
  static const emailLabel = 'Email (optional)';
  static const emailHint = 'name@example.com';
  static const languageLabel = 'App language';
  static const saveProfile = 'Save';
  static const profileSaved = 'Profile saved.';
  static const nameInvalid = 'Enter your name (up to 80 letters).';
  static const emailInvalid = 'Enter a valid email, or leave it empty.';
  static String childrenCount(int n) => n == 1 ? '1 child' : '$n children';
  static String memberSince(DateTime d) =>
      'Member since ${d.day} ${_month(d.month)} ${d.year}';
  static const noEmail = 'No email added';
  static const settingsTitle = 'Settings';
  static const parent = 'Parent';
  static const reports = 'Reports';
  static const dailyReport = 'Daily report';
  static String dailyAt(String time) => 'Every day at $time';
  static const weeklyReport = 'Weekly report + PDF';
  static const weeklyAt = 'Sundays at 9:00 AM';
  static const reportTime = 'Report time';
  static const studySchedule = 'Study schedule';
  static const dailyGoal = 'Daily goal';
  static String hours(int h) => h == 1 ? '1 hour' : '$h hours';
  static const preferredTime = 'Preferred time';
  static const children = 'Children';
  static String childLine(int grade) => 'Class $grade · Profile, PIN';
  static const account = 'Account';
  static const privacyAndData = 'Privacy & data';
  static const privacyRowSubtitle = 'Consent, your data, delete account';
  static const signOut = 'Sign out';
  static const signOutConfirmTitle = 'Sign out?';
  static const signOutConfirmBody =
      'You will need a new SMS code to sign in again on this phone.';
  static const cancel = 'Cancel';
  static const comingNext = 'Editing this arrives with the settings API.';
  static const saveFailed =
      'Could not save. Check your connection and try again.';

  static String timeOfDay(StudyTimeOfDay t) => switch (t) {
    StudyTimeOfDay.morning => 'Morning',
    StudyTimeOfDay.afternoon => 'Afternoon',
    StudyTimeOfDay.evening => 'Evening',
  };

  /// "8:00 PM".
  static String clock(int hour, int minute) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// "+91 98765 43210".
  static String phone(String e164) {
    if (e164.startsWith('+91') && e164.length == 13) {
      final n = e164.substring(3);
      return '+91 ${n.substring(0, 5)} ${n.substring(5)}';
    }
    return e164;
  }

  // Child profile.
  static const details = 'Details';
  static const name = 'Name';
  static const classLabel = 'Class';
  static String classValue(int grade) => 'Class $grade';
  static const boardMedium = 'Board · medium';
  static const learning = 'Learning';
  static const interestsSubjects = 'Interests & subjects';
  static const retakeCheck = 'Retake starting check';
  static const retakeCheckBody = 'Resets levels for all subjects';
  static const security = 'Security';
  static String resetPin(String name) => 'Reset $name’s PIN';
  static String resetPinBody(String name) =>
      '$name will choose a new 4-digit PIN';
  static const lockRule = 'Lock after 5 wrong tries';
  static const lockRuleBody = 'Locks the profile for 15 minutes';
  static String headerLine(int grade, String board, DateTime? joined) =>
      joined == null
      ? 'Class $grade · $board'
      : 'Class $grade · $board · joined ${joined.day} ${_month(joined.month)}';
  static String goalValue(ChildDetails d) => d.dailyGoalMinutes == null
      ? hours(d.dailyGoalHours)
      : (d.dailyGoalMinutes! % 60 == 0
            ? hours(d.dailyGoalMinutes! ~/ 60)
            : '${d.dailyGoalMinutes} min');

  static String medium(String code) => switch (code) {
    'en' => 'English',
    'hi' => 'Hindi',
    'mr' => 'Marathi',
    'bn' => 'Bengali',
    _ => code,
  };

  // Reset PIN sheet.
  static String newPinTitle(String name) => 'New PIN for $name';
  static const newPinBody = 'Choose 4 digits. Avoid 1234 or a birth year.';
  static const confirmPinTitle = 'Type it once more';
  static const confirmPinBody = 'Just to be sure it’s the same PIN.';
  static const pinMismatch = 'PINs don’t match — try again.';
  static const pinSaved = 'PIN updated';

  // Privacy & data.
  static const privacyTitle = 'Privacy & data';
  static String privacySubtitle(List<String> names) =>
      'How we protect ${joinNames(names)}’s data';
  static const consentGiven = 'Parent consent given';
  static const consentWithdrawn = 'Consent withdrawn — learning paused';
  static String consentLine(ConsentRecord c) =>
      'Consent notice ${c.noticeVersion} · accepted '
      '${c.acceptedAt.day} ${_month(c.acceptedAt.month)} ${c.acceptedAt.year}, '
      '${clock(c.acceptedAt.hour, c.acceptedAt.minute)}';
  static const readNotice = 'Read the notice';
  static const yourData = 'Your data';
  static const dataStoredIn = 'Data stored in';
  static const downloadData = 'Download our data';
  static const downloadDataBody = 'A copy of everything we store';
  static const voiceRecordings = 'Voice recordings';
  static String voiceBody(int days) => 'Auto-deleted after $days days';
  static const keepChats = 'Keep tutor chats';
  static const keepChatsBody = 'Used for reports — never for ads';
  static const dangerZone = 'Danger zone';
  static const dangerBody =
      'Withdrawing consent pauses learning. Deleting the account removes all data for every child.';
  static const withdrawConsent = 'Withdraw consent';
  static const deleteAccount = 'Delete account';
  static const withdrawTitle = 'Withdraw consent?';
  static const withdrawBody =
      'Learning pauses for every child until you give consent again. Your data is kept until you delete the account.';
  static const withdraw = 'Withdraw';
  static const withdrawn = 'Consent withdrawn. Learning is paused.';

  // Delete account.
  static const deleteTitle = 'Delete account and all data?';
  static String deleteBody(List<String> names) => names.isEmpty
      ? 'This removes everything for your family. It can’t be undone.'
      : 'This removes everything for ${joinNames(names)}. It can’t be undone.';
  static const deleteItem1 = 'Profiles, PINs and learning progress';
  static const deleteItem2 = 'Tutor chats, doubts and voice recordings';
  static const deleteItem3 = 'Homework, test results and reports';
  static const typeDelete = 'Type DELETE to confirm';
  static const deleteNote =
      'We finish deleting within 30 days, as per the DPDP Act.';
  static const deleteEverything = 'Delete everything';
  static const downloadFirst = 'Download my data first';

  /// "Aarav and Anya", "Neha, Aarav and Anya".
  static String joinNames(List<String> names) {
    if (names.isEmpty) return '';
    if (names.length == 1) return names.first;
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static String _month(int m) => _months[m - 1];
}
