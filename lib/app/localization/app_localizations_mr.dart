// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appName => 'सहजपाठ';

  @override
  String get tagline => 'तुमचा स्वतःचा AI शिक्षक';

  @override
  String get continueLabel => 'पुढे जा';

  @override
  String get back => 'मागे';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get loginTitle => 'पालकांचे स्वागत';

  @override
  String get loginSubtitle =>
      'तुमचा मोबाइल नंबर टाका. आम्ही तुम्हाला एकदाच वापरायचा कोड पाठवू.';

  @override
  String get mobileNumber => 'मोबाइल नंबर';

  @override
  String get mobileInvalid => 'बरोबर 10 अंकी मोबाइल नंबर टाका';

  @override
  String get sendCode => 'कोड पाठवा';

  @override
  String get otpTitle => 'कोड टाका';

  @override
  String otpSubtitle(String phone) {
    return 'आम्ही +91 $phone वर 6 अंकी कोड पाठवला आहे';
  }

  @override
  String get otpLabel => '6 अंकी कोड';

  @override
  String get otpInvalid => '6 अंकी कोड टाका';

  @override
  String get verify => 'पडताळा';

  @override
  String get resendCode => 'नवीन कोड पाठवा';

  @override
  String get changeNumber => 'नंबर बदला';

  @override
  String get studentLoginLink => 'मी विद्यार्थी आहे';

  @override
  String get studentLoginTitle => 'विद्यार्थी लॉगिन';

  @override
  String get studentLoginSubtitle => 'तुमचा स्टुडंट आयडी आणि पिन टाका.';

  @override
  String get studentId => 'स्टुडंट आयडी';

  @override
  String get studentIdInvalid => 'तुमचा स्टुडंट आयडी टाका';

  @override
  String get pin => 'पिन';

  @override
  String get pinInvalid => 'पिन 4 ते 6 अंकी असावा';

  @override
  String get parentLoginLink => 'मी पालक आहे';

  @override
  String get profilesTitle => 'आज कोण शिकणार?';

  @override
  String get profilesEmptyTitle => 'तुमचे पहिले मूल जोडा';

  @override
  String get profilesEmptyBody =>
      'प्रोफाइल तयार करा, म्हणजे शिक्षक योग्य बोर्ड, इयत्ता आणि भाषेत शिकवेल.';

  @override
  String get addChild => 'मूल जोडा';

  @override
  String classLabel(int grade) {
    return 'इयत्ता $grade';
  }

  @override
  String get consentTitle => 'तुमची संमती';

  @override
  String get consentBody =>
      'सहजपाठ तुमच्या मुलाला AI शिक्षकाद्वारे शिकवते. धडे तुमच्या मुलाला साजेसे करण्यासाठी आम्ही मुलाचे नाव, इयत्ता, भाषा, आवडीनिवडी आणि प्रगती जतन करतो. मूल माइक बटण दाबून धरते तेव्हाच आवाज रेकॉर्ड होतो. तुम्ही सेटिंग्जमधून कधीही सर्व डेटा हटवू शकता.';

  @override
  String get consentCheckbox =>
      'मी पालक किंवा कायदेशीर संरक्षक आहे आणि मला मान्य आहे.';

  @override
  String get childDetailsTitle => 'तुमच्या मुलाबद्दल';

  @override
  String get childName => 'मुलाचे नाव';

  @override
  String get childNameInvalid => 'नाव टाका (2 ते 40 अक्षरे)';

  @override
  String get board => 'बोर्ड';

  @override
  String get classSelect => 'इयत्ता';

  @override
  String get language => 'शिकवण्याची भाषा';

  @override
  String get interestsTitle => 'तुमच्या मुलाला काय आवडते?';

  @override
  String get interestsSubtitle =>
      'शिक्षक यावरून मुलाला आपलीशी वाटतील अशी उदाहरणे देतो.';

  @override
  String get createProfile => 'प्रोफाइल तयार करा';

  @override
  String stepOf(int current, int total) {
    return 'पायरी $current / $total';
  }

  @override
  String get navHome => 'मुख्य';

  @override
  String get navLearn => 'शिका';

  @override
  String get navProgress => 'प्रगती';

  @override
  String get navTutor => 'AI शिक्षक';

  @override
  String get navProfile => 'प्रोफाइल';

  @override
  String greeting(String name) {
    return 'नमस्कार, $name!';
  }

  @override
  String get homeReadyTitle => 'तुमचे धडे लवकरच येत आहेत';

  @override
  String get homeReadyBody =>
      'पहिला धडा प्रकाशित होताच तुमची रोजची योजना आणि प्रकरणे येथे दिसतील.';

  @override
  String get notAvailableTitle => 'लवकरच येत आहे';

  @override
  String get notAvailableBody =>
      'तुमच्या इयत्तेचे धडे प्रकाशित झाल्यावर हा भाग उघडेल.';

  @override
  String get profileTitle => 'प्रोफाइल';

  @override
  String get switchChild => 'मूल बदला';

  @override
  String get appearance => 'दिसणे';

  @override
  String get themeSystem => 'सिस्टम';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeDark => 'डार्क';

  @override
  String get appLanguage => 'ॲपची भाषा';

  @override
  String get genericError => 'काहीतरी चुकले. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get networkError => 'सर्व्हरशी संपर्क होत नाही. कनेक्शन तपासा.';

  @override
  String get loading => 'लोड होत आहे';
}
