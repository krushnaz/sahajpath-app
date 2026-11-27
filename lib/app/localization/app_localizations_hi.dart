// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'सहजपाठ';

  @override
  String get tagline => 'आपका अपना AI शिक्षक';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get back => 'वापस';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get loginTitle => 'अभिभावक, स्वागत है';

  @override
  String get loginSubtitle =>
      'अपना मोबाइल नंबर डालें। हम आपको एक बार का कोड भेजेंगे।';

  @override
  String get mobileNumber => 'मोबाइल नंबर';

  @override
  String get mobileInvalid => 'सही 10 अंकों का मोबाइल नंबर डालें';

  @override
  String get sendCode => 'कोड भेजें';

  @override
  String get otpTitle => 'कोड डालें';

  @override
  String otpSubtitle(String phone) {
    return 'हमने +91 $phone पर 6 अंकों का कोड भेजा है';
  }

  @override
  String get otpLabel => '6 अंकों का कोड';

  @override
  String get otpInvalid => '6 अंकों का कोड डालें';

  @override
  String get verify => 'सत्यापित करें';

  @override
  String get resendCode => 'नया कोड भेजें';

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get studentLoginLink => 'मैं विद्यार्थी हूँ';

  @override
  String get studentLoginTitle => 'विद्यार्थी लॉगिन';

  @override
  String get studentLoginSubtitle => 'अपना स्टूडेंट आईडी और पिन डालें।';

  @override
  String get studentId => 'स्टूडेंट आईडी';

  @override
  String get studentIdInvalid => 'अपना स्टूडेंट आईडी डालें';

  @override
  String get pin => 'पिन';

  @override
  String get pinInvalid => 'पिन 4 से 6 अंकों का होना चाहिए';

  @override
  String get parentLoginLink => 'मैं अभिभावक हूँ';

  @override
  String get profilesTitle => 'आज कौन पढ़ेगा?';

  @override
  String get profilesEmptyTitle => 'अपना पहला बच्चा जोड़ें';

  @override
  String get profilesEmptyBody =>
      'प्रोफ़ाइल बनाएँ ताकि शिक्षक सही बोर्ड, कक्षा और भाषा में पढ़ा सके।';

  @override
  String get addChild => 'बच्चा जोड़ें';

  @override
  String classLabel(int grade) {
    return 'कक्षा $grade';
  }

  @override
  String get consentTitle => 'आपकी सहमति';

  @override
  String get consentBody =>
      'सहजपाठ आपके बच्चे को AI शिक्षक से पढ़ाता है। पाठ को अपने अनुसार बनाने के लिए हम बच्चे का नाम, कक्षा, भाषा, रुचियाँ और प्रगति सहेजते हैं। आवाज़ तभी रिकॉर्ड होती है जब बच्चा माइक्रोफ़ोन बटन दबाए रखता है। आप सेटिंग्स से कभी भी सारा डेटा हटा सकते हैं।';

  @override
  String get consentCheckbox =>
      'मैं अभिभावक या कानूनी संरक्षक हूँ और सहमत हूँ।';

  @override
  String get childDetailsTitle => 'आपके बच्चे के बारे में';

  @override
  String get childName => 'बच्चे का नाम';

  @override
  String get childNameInvalid => 'नाम डालें (2 से 40 अक्षर)';

  @override
  String get board => 'बोर्ड';

  @override
  String get classSelect => 'कक्षा';

  @override
  String get language => 'पढ़ाई की भाषा';

  @override
  String get interestsTitle => 'आपके बच्चे को क्या पसंद है?';

  @override
  String get interestsSubtitle =>
      'शिक्षक इनसे ऐसे उदाहरण देता है जो आपके बच्चे को अपने लगें।';

  @override
  String get createProfile => 'प्रोफ़ाइल बनाएँ';

  @override
  String stepOf(int current, int total) {
    return 'चरण $current / $total';
  }

  @override
  String get navHome => 'होम';

  @override
  String get navLearn => 'सीखें';

  @override
  String get navProgress => 'प्रगति';

  @override
  String get navTutor => 'AI शिक्षक';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String greeting(String name) {
    return 'नमस्ते, $name!';
  }

  @override
  String get homeReadyTitle => 'आपके पाठ जल्द आ रहे हैं';

  @override
  String get homeReadyBody =>
      'पहला पाठ प्रकाशित होते ही आपकी दैनिक योजना और अध्याय यहाँ दिखेंगे।';

  @override
  String get notAvailableTitle => 'जल्द आ रहा है';

  @override
  String get notAvailableBody =>
      'आपकी कक्षा के पाठ प्रकाशित होने पर यह भाग खुलेगा।';

  @override
  String get profileTitle => 'प्रोफ़ाइल';

  @override
  String get switchChild => 'बच्चा बदलें';

  @override
  String get appearance => 'रूप';

  @override
  String get themeSystem => 'सिस्टम';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeDark => 'डार्क';

  @override
  String get appLanguage => 'ऐप की भाषा';

  @override
  String get genericError => 'कुछ गड़बड़ हो गई। कृपया फिर कोशिश करें।';

  @override
  String get networkError => 'सर्वर से संपर्क नहीं हो पा रहा। कनेक्शन जाँचें।';

  @override
  String get loading => 'लोड हो रहा है';
}
