// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'SmartSpend AI';

  @override
  String get appFailed => '应用加载失败。请检查终端错误。';

  @override
  String get settings => '设置';

  @override
  String get language => '语言';

  @override
  String get languageSubtitle => '选择你偏好的应用语言';

  @override
  String get chooseLanguage => '选择语言';

  @override
  String get chooseLanguageMessage => '选择你想在 SmartSpend AI 中使用的语言。';

  @override
  String languageChanged(String language) {
    return '语言已更改为 $language。';
  }

  @override
  String get english => '英语';

  @override
  String get urdu => '乌尔都语';

  @override
  String get arabic => '阿拉伯语';

  @override
  String get persian => '波斯语';

  @override
  String get german => '德语';

  @override
  String get chinese => '中文';

  @override
  String get french => '法语';

  @override
  String get spanish => '西班牙语';

  @override
  String get turkish => '土耳其语';

  @override
  String get hindi => '印地语';

  @override
  String get cancel => '取消';

  @override
  String get ok => '确定';
}
