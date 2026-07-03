// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'La aplicación no se pudo cargar. Revisa los errores de la terminal.';

  @override
  String get settings => 'Configuración';

  @override
  String get language => 'Idioma';

  @override
  String get languageSubtitle => 'Elige el idioma preferido de la aplicación';

  @override
  String get chooseLanguage => 'Elegir idioma';

  @override
  String get chooseLanguageMessage => 'Selecciona el idioma que quieres usar en SmartSpend AI.';

  @override
  String languageChanged(String language) {
    return 'El idioma se cambió a $language.';
  }

  @override
  String get english => 'Inglés';

  @override
  String get urdu => 'Urdu';

  @override
  String get arabic => 'Árabe';

  @override
  String get persian => 'Persa';

  @override
  String get german => 'Alemán';

  @override
  String get chinese => 'Chino';

  @override
  String get french => 'Francés';

  @override
  String get spanish => 'Español';

  @override
  String get turkish => 'Turco';

  @override
  String get hindi => 'Hindi';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'OK';
}
