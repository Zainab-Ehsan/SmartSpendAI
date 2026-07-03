// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'برنامه بارگیری نشد. لطفاً خطاهای ترمینال را بررسی کنید.';

  @override
  String get settings => 'تنظیمات';

  @override
  String get language => 'زبان';

  @override
  String get languageSubtitle => 'زبان مورد نظر برنامه را انتخاب کنید';

  @override
  String get chooseLanguage => 'انتخاب زبان';

  @override
  String get chooseLanguageMessage => 'زبانی را که می‌خواهید در SmartSpend AI استفاده کنید انتخاب کنید.';

  @override
  String languageChanged(String language) {
    return 'زبان به $language تغییر کرد.';
  }

  @override
  String get english => 'انگلیسی';

  @override
  String get urdu => 'اردو';

  @override
  String get arabic => 'عربی';

  @override
  String get persian => 'فارسی';

  @override
  String get german => 'آلمانی';

  @override
  String get chinese => 'چینی';

  @override
  String get french => 'فرانسوی';

  @override
  String get spanish => 'اسپانیایی';

  @override
  String get turkish => 'ترکی';

  @override
  String get hindi => 'هندی';

  @override
  String get cancel => 'لغو';

  @override
  String get ok => 'باشه';
}
