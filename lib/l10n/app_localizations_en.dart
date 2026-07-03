// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'App failed to load. Please check terminal errors.';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Choose your preferred app language';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get chooseLanguageMessage => 'Select the language you want to use in SmartSpend AI.';

  @override
  String languageChanged(String language) {
    return 'Language changed to $language.';
  }

  @override
  String get english => 'English';

  @override
  String get urdu => 'Urdu';

  @override
  String get arabic => 'Arabic';

  @override
  String get persian => 'Persian';

  @override
  String get german => 'German';

  @override
  String get chinese => 'Chinese';

  @override
  String get french => 'French';

  @override
  String get spanish => 'Spanish';

  @override
  String get turkish => 'Turkish';

  @override
  String get hindi => 'Hindi';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';
}
