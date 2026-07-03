// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'اسمارٹ اسپینڈ AI';

  @override
  String get appFailed => 'ایپ لوڈ نہیں ہو سکی۔ براہ کرم ٹرمینل کی خرابی چیک کریں۔';

  @override
  String get settings => 'سیٹنگز';

  @override
  String get language => 'زبان';

  @override
  String get languageSubtitle => 'اپنی پسندیدہ ایپ زبان منتخب کریں';

  @override
  String get chooseLanguage => 'زبان منتخب کریں';

  @override
  String get chooseLanguageMessage => 'SmartSpend AI کے لیے اپنی پسندیدہ زبان منتخب کریں۔';

  @override
  String languageChanged(String language) {
    return 'زبان $language میں تبدیل ہو گئی۔';
  }

  @override
  String get english => 'English';

  @override
  String get urdu => 'اردو';

  @override
  String get arabic => 'عربی';

  @override
  String get persian => 'فارسی';

  @override
  String get german => 'جرمن';

  @override
  String get chinese => 'چینی';

  @override
  String get french => 'فرانسیسی';

  @override
  String get spanish => 'ہسپانوی';

  @override
  String get turkish => 'ترکی';

  @override
  String get hindi => 'ہندی';

  @override
  String get cancel => 'منسوخ';

  @override
  String get ok => 'ٹھیک ہے';
}
