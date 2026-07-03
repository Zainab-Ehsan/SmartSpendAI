// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'Die App konnte nicht geladen werden. Bitte prüfen Sie die Terminalfehler.';

  @override
  String get settings => 'Einstellungen';

  @override
  String get language => 'Sprache';

  @override
  String get languageSubtitle => 'Wählen Sie Ihre bevorzugte App-Sprache';

  @override
  String get chooseLanguage => 'Sprache auswählen';

  @override
  String get chooseLanguageMessage => 'Wählen Sie die Sprache aus, die Sie in SmartSpend AI verwenden möchten.';

  @override
  String languageChanged(String language) {
    return 'Sprache wurde auf $language geändert.';
  }

  @override
  String get english => 'Englisch';

  @override
  String get urdu => 'Urdu';

  @override
  String get arabic => 'Arabisch';

  @override
  String get persian => 'Persisch';

  @override
  String get german => 'Deutsch';

  @override
  String get chinese => 'Chinesisch';

  @override
  String get french => 'Französisch';

  @override
  String get spanish => 'Spanisch';

  @override
  String get turkish => 'Türkisch';

  @override
  String get hindi => 'Hindi';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get ok => 'OK';
}
