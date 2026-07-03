// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'L’application n’a pas pu se charger. Veuillez vérifier les erreurs du terminal.';

  @override
  String get settings => 'Paramètres';

  @override
  String get language => 'Langue';

  @override
  String get languageSubtitle => 'Choisissez la langue préférée de l’application';

  @override
  String get chooseLanguage => 'Choisir la langue';

  @override
  String get chooseLanguageMessage => 'Sélectionnez la langue que vous souhaitez utiliser dans SmartSpend AI.';

  @override
  String languageChanged(String language) {
    return 'La langue a été changée en $language.';
  }

  @override
  String get english => 'Anglais';

  @override
  String get urdu => 'Ourdou';

  @override
  String get arabic => 'Arabe';

  @override
  String get persian => 'Persan';

  @override
  String get german => 'Allemand';

  @override
  String get chinese => 'Chinois';

  @override
  String get french => 'Français';

  @override
  String get spanish => 'Espagnol';

  @override
  String get turkish => 'Turc';

  @override
  String get hindi => 'Hindi';

  @override
  String get cancel => 'Annuler';

  @override
  String get ok => 'OK';
}
