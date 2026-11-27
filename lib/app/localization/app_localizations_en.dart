// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Sahajpath';

  @override
  String get tagline => 'Your personal AI teacher';

  @override
  String get continueLabel => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Try again';

  @override
  String get signOut => 'Sign out';

  @override
  String get loginTitle => 'Welcome, parent';

  @override
  String get loginSubtitle =>
      'Enter your mobile number. We will send you a one-time code.';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get mobileInvalid => 'Enter a valid 10-digit mobile number';

  @override
  String get sendCode => 'Send code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSubtitle(String phone) {
    return 'We sent a 6-digit code to +91 $phone';
  }

  @override
  String get otpLabel => '6-digit code';

  @override
  String get otpInvalid => 'Enter the 6-digit code';

  @override
  String get verify => 'Verify';

  @override
  String get resendCode => 'Send a new code';

  @override
  String get changeNumber => 'Change number';

  @override
  String get studentLoginLink => 'I am a student';

  @override
  String get studentLoginTitle => 'Student login';

  @override
  String get studentLoginSubtitle => 'Enter your student ID and PIN.';

  @override
  String get studentId => 'Student ID';

  @override
  String get studentIdInvalid => 'Enter your student ID';

  @override
  String get pin => 'PIN';

  @override
  String get pinInvalid => 'PIN must be 4 to 6 digits';

  @override
  String get parentLoginLink => 'I am a parent';

  @override
  String get profilesTitle => 'Who is learning today?';

  @override
  String get profilesEmptyTitle => 'Add your first child';

  @override
  String get profilesEmptyBody =>
      'Create a profile so the tutor can teach in the right board, class and language.';

  @override
  String get addChild => 'Add child';

  @override
  String classLabel(int grade) {
    return 'Class $grade';
  }

  @override
  String get consentTitle => 'Your consent';

  @override
  String get consentBody =>
      'Sahajpath teaches your child with an AI tutor. We store your child\'s name, class, language, interests and learning progress to personalise lessons. Voice is only recorded while your child holds the microphone button. You can delete all data at any time from Settings.';

  @override
  String get consentCheckbox =>
      'I am the parent or legal guardian and I agree.';

  @override
  String get childDetailsTitle => 'About your child';

  @override
  String get childName => 'Child\'s name';

  @override
  String get childNameInvalid => 'Enter a name (2 to 40 characters)';

  @override
  String get board => 'Board';

  @override
  String get classSelect => 'Class';

  @override
  String get language => 'Teaching language';

  @override
  String get interestsTitle => 'What does your child enjoy?';

  @override
  String get interestsSubtitle =>
      'The tutor uses these to give examples your child relates to.';

  @override
  String get createProfile => 'Create profile';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navLearn => 'Learn';

  @override
  String get navProgress => 'Progress';

  @override
  String get navTutor => 'AI Tutor';

  @override
  String get navProfile => 'Profile';

  @override
  String greeting(String name) {
    return 'Hello, $name!';
  }

  @override
  String get homeReadyTitle => 'Your lessons are on the way';

  @override
  String get homeReadyBody =>
      'Your daily plan and chapters will appear here as soon as your first lesson is published.';

  @override
  String get notAvailableTitle => 'Coming soon';

  @override
  String get notAvailableBody =>
      'This section will unlock when lessons are published for your class.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get switchChild => 'Switch child';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get appLanguage => 'App language';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get networkError => 'Cannot reach the server. Check your connection.';

  @override
  String get loading => 'Loading';
}
