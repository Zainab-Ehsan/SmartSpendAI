// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'ऐप लोड नहीं हो सका। कृपया टर्मिनल त्रुटियां जांचें।';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get language => 'भाषा';

  @override
  String get languageSubtitle => 'अपनी पसंदीदा ऐप भाषा चुनें';

  @override
  String get chooseLanguage => 'भाषा चुनें';

  @override
  String get chooseLanguageMessage => 'SmartSpend AI में उपयोग करने के लिए भाषा चुनें।';

  @override
  String languageChanged(String language) {
    return 'भाषा $language में बदल दी गई।';
  }

  @override
  String get english => 'अंग्रेज़ी';

  @override
  String get urdu => 'उर्दू';

  @override
  String get arabic => 'अरबी';

  @override
  String get persian => 'फ़ारसी';

  @override
  String get german => 'जर्मन';

  @override
  String get chinese => 'चीनी';

  @override
  String get french => 'फ्रेंच';

  @override
  String get spanish => 'स्पेनिश';

  @override
  String get turkish => 'तुर्की';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get ok => 'ठीक है';
}
