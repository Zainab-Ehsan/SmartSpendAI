// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => 'فشل تحميل التطبيق. يرجى التحقق من أخطاء الطرفية.';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languageSubtitle => 'اختر لغة التطبيق المفضلة لديك';

  @override
  String get chooseLanguage => 'اختر اللغة';

  @override
  String get chooseLanguageMessage => 'اختر اللغة التي تريد استخدامها في SmartSpend AI.';

  @override
  String languageChanged(String language) {
    return 'تم تغيير اللغة إلى $language.';
  }

  @override
  String get english => 'الإنجليزية';

  @override
  String get urdu => 'الأردية';

  @override
  String get arabic => 'العربية';

  @override
  String get persian => 'الفارسية';

  @override
  String get german => 'الألمانية';

  @override
  String get chinese => 'الصينية';

  @override
  String get french => 'الفرنسية';

  @override
  String get spanish => 'الإسبانية';

  @override
  String get turkish => 'التركية';

  @override
  String get hindi => 'الهندية';

  @override
  String get cancel => 'إلغاء';

  @override
  String get ok => 'حسناً';
}
