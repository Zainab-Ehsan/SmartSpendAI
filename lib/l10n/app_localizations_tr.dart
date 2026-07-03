// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'Uygulama yüklenemedi. Lütfen terminal hatalarını kontrol edin.';

  @override
  String get settings => 'Ayarlar';

  @override
  String get language => 'Dil';

  @override
  String get languageSubtitle => 'Tercih ettiğiniz uygulama dilini seçin';

  @override
  String get chooseLanguage => 'Dil Seç';

  @override
  String get chooseLanguageMessage => 'SmartSpend AI içinde kullanmak istediğiniz dili seçin.';

  @override
  String languageChanged(String language) {
    return 'Dil $language olarak değiştirildi.';
  }

  @override
  String get english => 'İngilizce';

  @override
  String get urdu => 'Urduca';

  @override
  String get arabic => 'Arapça';

  @override
  String get persian => 'Farsça';

  @override
  String get german => 'Almanca';

  @override
  String get chinese => 'Çince';

  @override
  String get french => 'Fransızca';

  @override
  String get spanish => 'İspanyolca';

  @override
  String get turkish => 'Türkçe';

  @override
  String get hindi => 'Hintçe';

  @override
  String get cancel => 'İptal';

  @override
  String get ok => 'Tamam';
}
