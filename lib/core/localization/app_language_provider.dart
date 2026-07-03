import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

final appLocaleProvider = StateProvider<Locale>((ref) {
  return const Locale('en');
});

final languageStorageProvider = Provider<LanguageStorage>((ref) {
  return LanguageStorage();
});

const supportedAppLanguages = [
  AppLanguageOption(
    code: 'en',
    englishName: 'English',
    nativeName: 'English',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'ur',
    englishName: 'Urdu',
    nativeName: 'اردو',
    isRtl: true,
  ),
  AppLanguageOption(
    code: 'ar',
    englishName: 'Arabic',
    nativeName: 'العربية',
    isRtl: true,
  ),
  AppLanguageOption(
    code: 'fa',
    englishName: 'Persian',
    nativeName: 'فارسی',
    isRtl: true,
  ),
  AppLanguageOption(
    code: 'de',
    englishName: 'German',
    nativeName: 'Deutsch',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'zh',
    englishName: 'Chinese',
    nativeName: '中文',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'fr',
    englishName: 'French',
    nativeName: 'Français',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'es',
    englishName: 'Spanish',
    nativeName: 'Español',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'tr',
    englishName: 'Turkish',
    nativeName: 'Türkçe',
    isRtl: false,
  ),
  AppLanguageOption(
    code: 'hi',
    englishName: 'Hindi',
    nativeName: 'हिन्दी',
    isRtl: false,
  ),
];

class AppLanguageOption {
  final String code;
  final String englishName;
  final String nativeName;
  final bool isRtl;

  const AppLanguageOption({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.isRtl,
  });

  Locale get locale => Locale(code);
}

class LanguageStorage {
  static const String _languageKey = 'smartspend_language_code';

  Future<String> loadLanguageCode() async {
    final preferences = await SharedPreferences.getInstance();
    final savedCode = preferences.getString(_languageKey);

    final isSupported = supportedAppLanguages.any(
      (language) => language.code == savedCode,
    );

    if (isSupported && savedCode != null) {
      return savedCode;
    }

    return 'en';
  }

  Future<void> saveLanguageCode(String languageCode) async {
    final preferences = await SharedPreferences.getInstance();

    final isSupported = supportedAppLanguages.any(
      (language) => language.code == languageCode,
    );

    final cleanCode = isSupported ? languageCode : 'en';

    await preferences.setString(_languageKey, cleanCode);
  }
}