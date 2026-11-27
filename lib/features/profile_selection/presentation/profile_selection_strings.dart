/// English copy for the profile chooser and child PIN entry, verbatim from the design.
abstract final class ProfileSelectionStrings {
  static const titleA = 'Who’s ';
  static const titleB = 'learning';
  static const titleC = '\ntoday?';
  static const body = 'Tap your profile to start.';
  static String classLabel(int grade) => 'Class $grade';
  static const addChild = 'Add child';
  static const newProfile = 'New profile';
  static const parentDashboard = 'Parent dashboard';
  static const setPin = 'Set PIN';
  static const accountMenu = 'Account';

  static const hi = 'Hi ';
  static String nameExclaim(String name) => '$name!';
  static const enterPin = '\nEnter your PIN';
  static const forgotPrefix = 'Forgot your PIN? ';
  static const askParent = 'Ask a parent';
  static const forgotTitle = 'Forgot your PIN?';
  static const forgotBody =
      'No problem! Ask your parent to open the Parent dashboard, go to Settings, choose your '
      'profile and tap “Reset PIN”. Then you can pick a new one.';
  static const gotIt = 'Got it';
  static const wrongPin = 'That PIN is not right. Try again.';
}
