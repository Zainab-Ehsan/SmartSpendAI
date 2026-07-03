import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/providers/auth_providers.dart';
import '../../budget/providers/budget_providers.dart';
import '../../expenses/providers/expense_providers.dart';
import '../data/user_settings_model.dart';
import '../providers/user_settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocale = ref.watch(appLocaleProvider);
    final t = _SettingsTexts(appLocale.languageCode);

    final user = ref.watch(firebaseAuthProvider).currentUser;
    final budgetStatus = ref.watch(budgetStatusProvider);
    final settingsAsync = ref.watch(userSettingsProvider);

    final email = user?.email ?? t.noEmailAvailable;
    final emailVerified = user?.emailVerified ?? false;

    final signInMethod = user?.providerData.any(
              (provider) => provider.providerId == 'google.com',
            ) ==
            true
        ? 'Google'
        : t.email;

    final baseCurrency = settingsAsync.when(
      data: (settings) => settings.baseCurrency,
      loading: () => 'PKR',
      error: (_, __) => 'PKR',
    );

    final selectedLanguage = t.languageName(appLocale.languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.settings),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SettingsHeaderCard(
              email: email,
              emailVerified: emailVerified,
              signInMethod: signInMethod,
              baseCurrency: baseCurrency,
              appSettingsText: t.appSettings,
              verifiedText: t.verified,
              pendingText: t.pending,
            ),

            const SizedBox(height: 16),

            _SettingsSectionCard(
              title: t.preferences,
              children: [
                _SettingsTile(
                  icon: Icons.language_rounded,
                  title: t.language,
                  subtitle: t.languageSubtitle,
                  trailingText: selectedLanguage,
                  onTap: () {
                    _showLanguagePicker(
                      context: context,
                      ref: ref,
                      t: t,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.payments_outlined,
                  title: t.baseCurrency,
                  subtitle: t.baseCurrencySubtitle(baseCurrency),
                  trailingText: baseCurrency,
                  onTap: () {
                    _showBaseCurrencyPicker(
                      context: context,
                      ref: ref,
                      selectedCurrency: baseCurrency,
                      t: t,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.currency_exchange_rounded,
                  title: t.currencyRates,
                  subtitle: t.currencyRatesSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () => context.push(AppRoutes.currencyExchange),
                ),
                _SettingsTile(
                  icon: Icons.savings_outlined,
                  title: t.budgetAlerts,
                  subtitle: budgetStatus.hasBudget
                      ? t.budgetAlertsActiveSubtitle
                      : t.budgetAlertsOffSubtitle,
                  trailingText: budgetStatus.hasBudget ? t.active : t.off,
                  onTap: () => context.push(AppRoutes.budget),
                ),
                _SettingsTile(
                  icon: Icons.flag_rounded,
                  title: t.savingsGoals,
                  subtitle: t.savingsGoalsSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () => context.push(AppRoutes.savingsGoals),
                ),
                _SettingsTile(
                  icon: Icons.event_repeat_rounded,
                  title: t.recurringBills,
                  subtitle: t.recurringBillsSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () => context.push(AppRoutes.recurringBills),
                  showDivider: false,
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SettingsSectionCard(
              title: t.security,
              children: [
                _SettingsTile(
                  icon: emailVerified
                      ? Icons.verified_user_rounded
                      : Icons.mark_email_unread_outlined,
                  title: t.emailStatus,
                  subtitle: emailVerified
                      ? t.emailVerifiedSubtitle
                      : t.emailPendingSubtitle,
                  trailingText: emailVerified ? t.verified : t.pending,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.emailStatus,
                      message: emailVerified
                          ? t.emailVerifiedMessage
                          : t.emailPendingMessage,
                      okText: t.ok,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.login_rounded,
                  title: t.signInMethod,
                  subtitle: t.signInMethodSubtitle,
                  trailingText: signInMethod,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.signInMethod,
                      message: t.signInMethodMessage,
                      okText: t.ok,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  title: t.accountProtection,
                  subtitle: t.accountProtectionSubtitle,
                  trailingIcon: Icons.info_outline_rounded,
                  showDivider: false,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.accountProtection,
                      message: t.accountProtectionMessage,
                      okText: t.ok,
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SettingsSectionCard(
              title: t.dataPrivacy,
              children: [
                _SettingsTile(
                  icon: Icons.visibility_off_outlined,
                  title: t.privateRecords,
                  subtitle: t.privateRecordsSubtitle,
                  trailingText: t.on,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.privateRecords,
                      message: t.privateRecordsMessage,
                      okText: t.ok,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.cloud_done_outlined,
                  title: t.cloudSync,
                  subtitle: t.cloudSyncSubtitle,
                  trailingText: t.enabled,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.cloudSync,
                      message: t.cloudSyncMessage,
                      okText: t.ok,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.receipt_long_outlined,
                  title: t.reportsExport,
                  subtitle: t.reportsExportSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  showDivider: false,
                  onTap: () => context.push(AppRoutes.reports),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SettingsSectionCard(
              title: t.manageStoredData,
              children: [
                _SettingsTile(
                  icon: Icons.delete_sweep_outlined,
                  title: t.clearAllTransactions,
                  subtitle: t.clearAllTransactionsSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () {
                    _clearAllTransactions(
                      context: context,
                      ref: ref,
                      t: t,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.savings_outlined,
                  title: t.clearCurrentBudget,
                  subtitle: t.clearCurrentBudgetSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () {
                    _clearCurrentBudget(
                      context: context,
                      ref: ref,
                      t: t,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.warning_amber_rounded,
                  title: t.resetAppData,
                  subtitle: t.resetAppDataSubtitle,
                  trailingIcon: Icons.chevron_right_rounded,
                  showDivider: false,
                  onTap: () {
                    _resetAppData(
                      context: context,
                      ref: ref,
                      t: t,
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            _SettingsSectionCard(
              title: t.appInformation,
              children: [
                _SettingsTile(
                  icon: Icons.smart_toy_outlined,
                  title: 'SmartSpend AI',
                  subtitle: t.appInfoSubtitle,
                  trailingText: 'v1.0.0',
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: 'SmartSpend AI',
                      message: t.appInfoMessage,
                      okText: t.ok,
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.auto_graph_rounded,
                  title: t.currentFeatures,
                  subtitle: t.currentFeaturesSubtitle,
                  trailingIcon: Icons.info_outline_rounded,
                  showDivider: false,
                  onTap: () {
                    _showInfoDialog(
                      context: context,
                      title: t.currentFeatures,
                      message: t.currentFeaturesMessage,
                      okText: t.ok,
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _clearAllTransactions({
    required BuildContext context,
    required WidgetRef ref,
    required _SettingsTexts t,
  }) async {
    final confirmed = await _confirmDangerAction(
      context: context,
      title: t.clearAllTransactionsQuestion,
      message: t.clearAllTransactionsMessage,
      confirmText: t.clearTransactions,
      cancelText: t.cancel,
    );

    if (!confirmed) return;

    try {
      final deletedCount = await _runWithLoading<int>(
        context: context,
        message: t.deletingTransactions,
        task: () {
          return ref.read(expenseRepositoryProvider).deleteAllExpenses();
        },
      );

      _invalidateFinanceProviders(ref);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.transactionsDeleted(deletedCount),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Future<void> _clearCurrentBudget({
    required BuildContext context,
    required WidgetRef ref,
    required _SettingsTexts t,
  }) async {
    final confirmed = await _confirmDangerAction(
      context: context,
      title: t.clearCurrentBudgetQuestion,
      message: t.clearCurrentBudgetMessage,
      confirmText: t.clearBudget,
      cancelText: t.cancel,
    );

    if (!confirmed) return;

    try {
      await _runWithLoading<void>(
        context: context,
        message: t.deletingCurrentBudget,
        task: () {
          return ref.read(budgetRepositoryProvider).deleteCurrentMonthBudget();
        },
      );

      ref.invalidate(currentMonthBudgetProvider);
      ref.invalidate(budgetStatusProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.currentBudgetCleared),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Future<void> _resetAppData({
    required BuildContext context,
    required WidgetRef ref,
    required _SettingsTexts t,
  }) async {
    final confirmed = await _confirmDangerAction(
      context: context,
      title: t.resetAppDataQuestion,
      message: t.resetAppDataMessage,
      confirmText: t.resetData,
      cancelText: t.cancel,
    );

    if (!confirmed) return;

    try {
      final result = await _runWithLoading<_ResetDataResult>(
        context: context,
        message: t.resettingAppData,
        task: () async {
          final deletedTransactions =
              await ref.read(expenseRepositoryProvider).deleteAllExpenses();

          final deletedBudgets =
              await ref.read(budgetRepositoryProvider).deleteAllBudgets();

          return _ResetDataResult(
            deletedTransactions: deletedTransactions,
            deletedBudgets: deletedBudgets,
          );
        },
      );

      _invalidateFinanceProviders(ref);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.appDataResetComplete(
              transactions: result.deletedTransactions,
              budgets: result.deletedBudgets,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  void _invalidateFinanceProviders(WidgetRef ref) {
    ref.invalidate(recentExpensesProvider);
    ref.invalidate(currentMonthExpensesProvider);
    ref.invalidate(currentMonthSummaryProvider);
    ref.invalidate(displayMonthSummaryProvider);
    ref.invalidate(currentMonthBudgetProvider);
    ref.invalidate(budgetStatusProvider);
  }

  Future<T> _runWithLoading<T>({
    required BuildContext context,
    required String message,
    required Future<T> Function() task,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(message),
                ),
              ],
            ),
          ),
        );
      },
    );

    try {
      return await task();
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Future<bool> _confirmDangerAction({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmText,
    required String cancelText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFEF4444),
            size: 42,
          ),
          title: Text(title),
          content: Text(
            message,
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancelText),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmText),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  void _showLanguagePicker({
    required BuildContext context,
    required WidgetRef ref,
    required _SettingsTexts t,
  }) {
    final currentLocale = ref.read(appLocaleProvider);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.chooseLanguage,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.chooseLanguageMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: supportedAppLanguages.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final language = supportedAppLanguages[index];
                      final isSelected =
                          language.code == currentLocale.languageCode;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.10),
                          child: Text(
                            language.code.toUpperCase(),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          language.nativeName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        subtitle: Text(language.englishName),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () async {
                          Navigator.pop(bottomSheetContext);

                          await ref
                              .read(languageStorageProvider)
                              .saveLanguageCode(language.code);

                          ref.read(appLocaleProvider.notifier).state =
                              Locale(language.code);

                          if (!context.mounted) return;

                          final newTexts = _SettingsTexts(language.code);
                          final languageName =
                              newTexts.languageName(language.code);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                newTexts.languageChanged(languageName),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showBaseCurrencyPicker({
    required BuildContext context,
    required WidgetRef ref,
    required String selectedCurrency,
    required _SettingsTexts t,
  }) {
    final currencies = UserSettingsModel.supportedBaseCurrencies;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.chooseBaseCurrency,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.chooseBaseCurrencyMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: currencies.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final currency = currencies[index];
                      final isSelected = currency == selectedCurrency;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.10),
                          child: Text(
                            currency.substring(0, 1),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        title: Text(
                          currency,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        subtitle: Text(t.currencyName(currency)),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () async {
                          Navigator.pop(bottomSheetContext);

                          try {
                            await ref
                                .read(userSettingsRepositoryProvider)
                                .updateBaseCurrency(currency);

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  t.baseCurrencyChanged(currency),
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e
                                      .toString()
                                      .replaceFirst('Exception: ', ''),
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showInfoDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String okText,
  }) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(
            message,
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(okText),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsTexts {
  final String code;

  const _SettingsTexts(this.code);

  String _v({
    required String en,
    String? ur,
    String? ar,
    String? fa,
    String? de,
    String? zh,
    String? fr,
    String? es,
    String? tr,
    String? hi,
  }) {
    switch (code) {
      case 'ur':
        return ur ?? en;
      case 'ar':
        return ar ?? en;
      case 'fa':
        return fa ?? en;
      case 'de':
        return de ?? en;
      case 'zh':
        return zh ?? en;
      case 'fr':
        return fr ?? en;
      case 'es':
        return es ?? en;
      case 'tr':
        return tr ?? en;
      case 'hi':
        return hi ?? en;
      case 'en':
      default:
        return en;
    }
  }

  String get settings => _v(
        en: 'Settings',
        ur: 'سیٹنگز',
        ar: 'الإعدادات',
        fa: 'تنظیمات',
        de: 'Einstellungen',
        zh: '设置',
        fr: 'Paramètres',
        es: 'Configuración',
        tr: 'Ayarlar',
        hi: 'सेटिंग्स',
      );

  String get appSettings => _v(
        en: 'App Settings',
        ur: 'ایپ سیٹنگز',
        ar: 'إعدادات التطبيق',
        fa: 'تنظیمات برنامه',
        de: 'App-Einstellungen',
        zh: '应用设置',
        fr: 'Paramètres de l’application',
        es: 'Configuración de la app',
        tr: 'Uygulama Ayarları',
        hi: 'ऐप सेटिंग्स',
      );

  String get preferences => _v(
        en: 'Preferences',
        ur: 'ترجیحات',
        ar: 'التفضيلات',
        fa: 'ترجیحات',
        de: 'Präferenzen',
        zh: '偏好设置',
        fr: 'Préférences',
        es: 'Preferencias',
        tr: 'Tercihler',
        hi: 'प्राथमिकताएं',
      );

  String get language => _v(
        en: 'Language',
        ur: 'زبان',
        ar: 'اللغة',
        fa: 'زبان',
        de: 'Sprache',
        zh: '语言',
        fr: 'Langue',
        es: 'Idioma',
        tr: 'Dil',
        hi: 'भाषा',
      );

  String get languageSubtitle => _v(
        en: 'Choose your preferred app language',
        ur: 'اپنی پسندیدہ ایپ زبان منتخب کریں',
        ar: 'اختر لغة التطبيق المفضلة لديك',
        fa: 'زبان مورد نظر برنامه را انتخاب کنید',
        de: 'Wählen Sie Ihre bevorzugte App-Sprache',
        zh: '选择你偏好的应用语言',
        fr: 'Choisissez la langue préférée de l’application',
        es: 'Elige el idioma preferido de la aplicación',
        tr: 'Tercih ettiğiniz uygulama dilini seçin',
        hi: 'अपनी पसंदीदा ऐप भाषा चुनें',
      );

  String get chooseLanguage => _v(
        en: 'Choose Language',
        ur: 'زبان منتخب کریں',
        ar: 'اختر اللغة',
        fa: 'انتخاب زبان',
        de: 'Sprache auswählen',
        zh: '选择语言',
        fr: 'Choisir la langue',
        es: 'Elegir idioma',
        tr: 'Dil Seç',
        hi: 'भाषा चुनें',
      );

  String get chooseLanguageMessage => _v(
        en: 'Select the language you want to use in SmartSpend AI.',
        ur: 'SmartSpend AI کے لیے اپنی پسندیدہ زبان منتخب کریں۔',
        ar: 'اختر اللغة التي تريد استخدامها في SmartSpend AI.',
        fa: 'زبانی را که می‌خواهید در SmartSpend AI استفاده کنید انتخاب کنید.',
        de:
            'Wählen Sie die Sprache aus, die Sie in SmartSpend AI verwenden möchten.',
        zh: '选择你想在 SmartSpend AI 中使用的语言。',
        fr:
            'Sélectionnez la langue que vous souhaitez utiliser dans SmartSpend AI.',
        es: 'Selecciona el idioma que quieres usar en SmartSpend AI.',
        tr: 'SmartSpend AI içinde kullanmak istediğiniz dili seçin.',
        hi: 'SmartSpend AI में उपयोग करने के लिए भाषा चुनें।',
      );

  String get baseCurrency => _v(
        en: 'Base Currency',
        ur: 'بنیادی کرنسی',
        ar: 'العملة الأساسية',
        fa: 'ارز پایه',
        de: 'Basiswährung',
        zh: '基础货币',
        fr: 'Devise de base',
        es: 'Moneda base',
        tr: 'Temel Para Birimi',
        hi: 'Base Currency',
      );

  String baseCurrencySubtitle(String currency) => _v(
        en: '$currency is used as your selected reporting currency',
        ur: '$currency آپ کی selected reporting currency کے طور پر استعمال ہو رہی ہے',
        ar: 'يتم استخدام $currency كعملة التقارير المحددة',
        fa: '$currency به عنوان ارز گزارش انتخابی استفاده می‌شود',
        de: '$currency wird als Berichtswährung verwendet',
        zh: '$currency 被用作你的报告货币',
        fr: '$currency est utilisée comme devise de rapport',
        es: '$currency se usa como moneda de informes',
        tr: '$currency seçili raporlama para biriminizdir',
        hi: '$currency आपकी selected reporting currency है',
      );

  String get chooseBaseCurrency => _v(
        en: 'Choose Base Currency',
        ur: 'بنیادی کرنسی منتخب کریں',
        ar: 'اختر العملة الأساسية',
        fa: 'انتخاب ارز پایه',
        de: 'Basiswährung auswählen',
        zh: '选择基础货币',
        fr: 'Choisir la devise de base',
        es: 'Elegir moneda base',
        tr: 'Temel Para Birimi Seç',
        hi: 'Base Currency चुनें',
      );

  String get chooseBaseCurrencyMessage => _v(
        en: 'This currency will be used as your preferred reporting currency.',
        ur: 'یہ کرنسی آپ کی preferred reporting currency کے طور پر استعمال ہوگی۔',
        ar: 'سيتم استخدام هذه العملة كعملة التقارير المفضلة لديك.',
        fa: 'این ارز به عنوان ارز گزارش ترجیحی شما استفاده می‌شود.',
        de: 'Diese Währung wird als bevorzugte Berichtswährung verwendet.',
        zh: '此货币将作为你的首选报告货币。',
        fr: 'Cette devise sera utilisée comme devise de rapport préférée.',
        es: 'Esta moneda se usará como tu moneda de informes.',
        tr: 'Bu para birimi tercih edilen raporlama para biriminiz olacak.',
        hi: 'यह currency आपकी preferred reporting currency होगी।',
      );

  String baseCurrencyChanged(String currency) => _v(
        en: 'Base currency changed to $currency.',
        ur: 'Base currency $currency میں تبدیل ہو گئی۔',
        ar: 'تم تغيير العملة الأساسية إلى $currency.',
        fa: 'ارز پایه به $currency تغییر کرد.',
        de: 'Basiswährung wurde auf $currency geändert.',
        zh: '基础货币已更改为 $currency。',
        fr: 'Devise de base changée en $currency.',
        es: 'Moneda base cambiada a $currency.',
        tr: 'Temel para birimi $currency olarak değiştirildi.',
        hi: 'Base currency $currency में बदल गई।',
      );

  String get currencyRates => _v(
        en: 'Currency Rates',
        ur: 'کرنسی ریٹس',
        ar: 'أسعار العملات',
        fa: 'نرخ ارز',
        de: 'Währungskurse',
        zh: '货币汇率',
        fr: 'Taux de change',
        es: 'Tipos de cambio',
        tr: 'Döviz Kurları',
        hi: 'मुद्रा दरें',
      );

  String get currencyRatesSubtitle => _v(
        en: 'View live exchange-rate conversion',
        ur: 'Live exchange-rate conversion دیکھیں',
        ar: 'عرض تحويل أسعار الصرف المباشر',
        fa: 'تبدیل نرخ ارز زنده را ببینید',
        de: 'Live-Wechselkursumrechnung anzeigen',
        zh: '查看实时汇率转换',
        fr: 'Voir la conversion en direct',
        es: 'Ver conversión en vivo',
        tr: 'Canlı kur dönüşümünü gör',
        hi: 'Live exchange-rate conversion देखें',
      );

  String get budgetAlerts => _v(
        en: 'Budget Alerts',
        ur: 'بجٹ الرٹس',
        ar: 'تنبيهات الميزانية',
        fa: 'هشدارهای بودجه',
        de: 'Budgetwarnungen',
        zh: '预算提醒',
        fr: 'Alertes budget',
        es: 'Alertas de presupuesto',
        tr: 'Bütçe Uyarıları',
        hi: 'बजट अलर्ट',
      );

  String get budgetAlertsActiveSubtitle => _v(
        en: 'Active for your current monthly budget',
        ur: 'آپ کے current monthly budget کے لیے active ہے',
        ar: 'نشط لميزانيتك الشهرية الحالية',
        fa: 'برای بودجه ماهانه فعلی فعال است',
        de: 'Aktiv für Ihr aktuelles Monatsbudget',
        zh: '已为当前月度预算启用',
        fr: 'Actif pour votre budget mensuel',
        es: 'Activo para tu presupuesto mensual',
        tr: 'Mevcut aylık bütçeniz için aktif',
        hi: 'Current monthly budget के लिए active है',
      );

  String get budgetAlertsOffSubtitle => _v(
        en: 'Set a monthly budget to enable alerts',
        ur: 'Alerts enable کرنے کے لیے monthly budget set کریں',
        ar: 'حدد ميزانية شهرية لتفعيل التنبيهات',
        fa: 'برای فعال‌سازی هشدارها بودجه ماهانه تنظیم کنید',
        de: 'Monatsbudget festlegen, um Warnungen zu aktivieren',
        zh: '设置月度预算以启用提醒',
        fr: 'Définissez un budget pour activer les alertes',
        es: 'Establece presupuesto mensual para activar alertas',
        tr: 'Uyarılar için aylık bütçe belirleyin',
        hi: 'Alerts enable करने के लिए monthly budget set करें',
      );

  String get savingsGoals => _v(
        en: 'Savings Goals',
        ur: 'سیونگ گولز',
        ar: 'أهداف الادخار',
        fa: 'اهداف پس‌انداز',
        de: 'Sparziele',
        zh: '储蓄目标',
        fr: 'Objectifs d’épargne',
        es: 'Metas de ahorro',
        tr: 'Tasarruf Hedefleri',
        hi: 'बचत लक्ष्य',
      );

  String get savingsGoalsSubtitle => _v(
        en: 'Create and track personal saving targets',
        ur: 'Personal saving targets بنائیں اور track کریں',
        ar: 'أنشئ وتتبع أهداف الادخار الشخصية',
        fa: 'اهداف پس‌انداز شخصی را ایجاد و پیگیری کنید',
        de: 'Persönliche Sparziele erstellen und verfolgen',
        zh: '创建并跟踪个人储蓄目标',
        fr: 'Créez et suivez vos objectifs d’épargne',
        es: 'Crea y sigue metas de ahorro',
        tr: 'Kişisel tasarruf hedeflerini oluştur ve takip et',
        hi: 'Personal saving targets बनाएं और track करें',
      );

  String get recurringBills => _v(
        en: 'Recurring Bills',
        ur: 'Recurring Bills',
        ar: 'الفواتير المتكررة',
        fa: 'قبض‌های تکراری',
        de: 'Wiederkehrende Rechnungen',
        zh: '周期账单',
        fr: 'Factures récurrentes',
        es: 'Facturas recurrentes',
        tr: 'Tekrarlayan Faturalar',
        hi: 'Recurring Bills',
      );

  String get recurringBillsSubtitle => _v(
        en: 'Manage monthly subscriptions and bills',
        ur: 'Monthly subscriptions اور bills manage کریں',
        ar: 'إدارة الاشتراكات والفواتير الشهرية',
        fa: 'اشتراک‌ها و قبض‌های ماهانه را مدیریت کنید',
        de: 'Monatliche Abos und Rechnungen verwalten',
        zh: '管理每月订阅和账单',
        fr: 'Gérez abonnements et factures mensuelles',
        es: 'Gestiona suscripciones y facturas',
        tr: 'Aylık abonelikleri ve faturaları yönet',
        hi: 'Monthly subscriptions और bills manage करें',
      );

  String get security => _v(
        en: 'Security',
        ur: 'سیکیورٹی',
        ar: 'الأمان',
        fa: 'امنیت',
        de: 'Sicherheit',
        zh: '安全',
        fr: 'Sécurité',
        es: 'Seguridad',
        tr: 'Güvenlik',
        hi: 'सुरक्षा',
      );

  String get emailStatus => _v(
        en: 'Email Status',
        ur: 'ای میل اسٹیٹس',
        ar: 'حالة البريد الإلكتروني',
        fa: 'وضعیت ایمیل',
        de: 'E-Mail-Status',
        zh: '邮箱状态',
        fr: 'Statut e-mail',
        es: 'Estado del correo',
        tr: 'E-posta Durumu',
        hi: 'Email Status',
      );

  String get emailVerifiedSubtitle => _v(
        en: 'Your email is verified',
        ur: 'آپ کا email verified ہے',
        ar: 'بريدك الإلكتروني موثق',
        fa: 'ایمیل شما تأیید شده است',
        de: 'Ihre E-Mail ist verifiziert',
        zh: '你的邮箱已验证',
        fr: 'Votre e-mail est vérifié',
        es: 'Tu correo está verificado',
        tr: 'E-postanız doğrulandı',
        hi: 'आपका email verified है',
      );

  String get emailPendingSubtitle => _v(
        en: 'Please verify your email for account security',
        ur: 'Account security کے لیے email verify کریں',
        ar: 'يرجى توثيق بريدك الإلكتروني لأمان الحساب',
        fa: 'برای امنیت حساب، ایمیل خود را تأیید کنید',
        de: 'Bitte verifizieren Sie Ihre E-Mail für die Kontosicherheit',
        zh: '请验证邮箱以保护账户',
        fr: 'Veuillez vérifier votre e-mail pour la sécurité',
        es: 'Verifica tu correo para seguridad',
        tr: 'Hesap güvenliği için e-postanızı doğrulayın',
        hi: 'Account security के लिए email verify करें',
      );

  String get emailVerifiedMessage => _v(
        en: 'Your email address has been verified successfully.',
        ur: 'آپ کا email address کامیابی سے verify ہو گیا ہے۔',
        ar: 'تم توثيق بريدك الإلكتروني بنجاح.',
        fa: 'آدرس ایمیل شما با موفقیت تأیید شد.',
        de: 'Ihre E-Mail-Adresse wurde erfolgreich verifiziert.',
        zh: '你的邮箱地址已成功验证。',
        fr: 'Votre adresse e-mail a été vérifiée.',
        es: 'Tu correo se verificó correctamente.',
        tr: 'E-posta adresiniz başarıyla doğrulandı.',
        hi: 'आपका email address successfully verify हो गया है।',
      );

  String get emailPendingMessage => _v(
        en:
            'Your email is not verified yet. Please check your inbox or spam folder for the verification email.',
        ur:
            'آپ کا email ابھی verified نہیں۔ Verification email کے لیے inbox یا spam folder check کریں۔',
        ar:
            'لم يتم توثيق بريدك بعد. تحقق من البريد الوارد أو مجلد الرسائل غير المرغوب فيها.',
        fa:
            'ایمیل شما هنوز تأیید نشده است. صندوق ورودی یا پوشه اسپم را بررسی کنید.',
        de:
            'Ihre E-Mail ist noch nicht verifiziert. Prüfen Sie Posteingang oder Spam.',
        zh: '你的邮箱尚未验证。请检查收件箱或垃圾邮件。',
        fr:
            'Votre e-mail n’est pas encore vérifié. Vérifiez la boîte de réception ou spam.',
        es: 'Tu correo aún no está verificado. Revisa bandeja o spam.',
        tr:
            'E-postanız henüz doğrulanmadı. Gelen kutusu veya spam klasörünü kontrol edin.',
        hi: 'आपका email अभी verified नहीं है। Inbox या spam folder check करें।',
      );

  String get signInMethod => _v(
        en: 'Sign-in Method',
        ur: 'Sign-in Method',
        ar: 'طريقة تسجيل الدخول',
        fa: 'روش ورود',
        de: 'Anmeldemethode',
        zh: '登录方式',
        fr: 'Méthode de connexion',
        es: 'Método de inicio',
        tr: 'Giriş Yöntemi',
        hi: 'Sign-in Method',
      );

  String get signInMethodSubtitle => _v(
        en: 'Current account login method',
        ur: 'Current account login method',
        ar: 'طريقة تسجيل الدخول الحالية',
        fa: 'روش ورود فعلی حساب',
        de: 'Aktuelle Konto-Anmeldemethode',
        zh: '当前账户登录方式',
        fr: 'Méthode de connexion actuelle',
        es: 'Método actual de acceso',
        tr: 'Mevcut hesap giriş yöntemi',
        hi: 'Current account login method',
      );

  String get signInMethodMessage => _v(
        en: 'This shows how your account is currently connected to SmartSpend AI.',
        ur: 'یہ دکھاتا ہے کہ آپ کا account SmartSpend AI سے کیسے connected ہے۔',
        ar: 'يوضح هذا كيف يتم ربط حسابك حالياً بـ SmartSpend AI.',
        fa: 'این نشان می‌دهد حساب شما چگونه به SmartSpend AI متصل است.',
        de: 'Dies zeigt, wie Ihr Konto mit SmartSpend AI verbunden ist.',
        zh: '这显示你的账户当前如何连接到 SmartSpend AI。',
        fr: 'Cela montre comment votre compte est connecté à SmartSpend AI.',
        es: 'Esto muestra cómo tu cuenta está conectada a SmartSpend AI.',
        tr: 'Bu, hesabınızın SmartSpend AI’a nasıl bağlı olduğunu gösterir.',
        hi: 'यह दिखाता है कि आपका account SmartSpend AI से कैसे connected है।',
      );

  String get accountProtection => _v(
        en: 'Account Protection',
        ur: 'اکاؤنٹ پروٹیکشن',
        ar: 'حماية الحساب',
        fa: 'حفاظت حساب',
        de: 'Kontoschutz',
        zh: '账户保护',
        fr: 'Protection du compte',
        es: 'Protección de cuenta',
        tr: 'Hesap Koruması',
        hi: 'Account Protection',
      );

  String get accountProtectionSubtitle => _v(
        en: 'Your financial records are private to your account',
        ur: 'آپ کے financial records صرف آپ کے account تک private ہیں',
        ar: 'سجلاتك المالية خاصة بحسابك',
        fa: 'رکوردهای مالی شما فقط برای حساب شما خصوصی است',
        de: 'Ihre Finanzdaten sind privat für Ihr Konto',
        zh: '你的财务记录仅对你的账户私密',
        fr: 'Vos données financières sont privées',
        es: 'Tus registros financieros son privados',
        tr: 'Finans kayıtlarınız hesabınıza özeldir',
        hi: 'आपके financial records आपके account तक private हैं',
      );

  String get accountProtectionMessage => _v(
        en:
            'Your income, expense, budget, savings goals, recurring bills, and analytics data are linked only to your signed-in account. Do not share your password with anyone.',
        ur:
            'آپ کی income، expense، budget، savings goals، recurring bills اور analytics data صرف signed-in account سے linked ہیں۔ اپنا password کسی سے share نہ کریں۔',
        ar:
            'بيانات الدخل والمصروفات والميزانية والأهداف والفواتير والتحليلات مرتبطة فقط بحسابك. لا تشارك كلمة المرور.',
        fa:
            'داده‌های درآمد، هزینه، بودجه، اهداف، قبض‌ها و تحلیل‌ها فقط به حساب واردشده شما متصل است. رمز عبور را به کسی ندهید.',
        de:
            'Ihre Daten sind nur mit Ihrem angemeldeten Konto verbunden. Teilen Sie Ihr Passwort nicht.',
        zh: '你的收入、支出、预算、目标、账单和分析数据仅与你登录的账户关联。不要分享密码。',
        fr:
            'Vos données sont liées uniquement à votre compte connecté. Ne partagez pas votre mot de passe.',
        es: 'Tus datos están vinculados solo a tu cuenta. No compartas tu contraseña.',
        tr:
            'Verileriniz yalnızca giriş yaptığınız hesaba bağlıdır. Şifrenizi paylaşmayın.',
        hi:
            'आपका data सिर्फ signed-in account से linked है। Password share न करें।',
      );

  String get dataPrivacy => _v(
        en: 'Data & Privacy',
        ur: 'Data & Privacy',
        ar: 'البيانات والخصوصية',
        fa: 'داده و حریم خصوصی',
        de: 'Daten & Datenschutz',
        zh: '数据与隐私',
        fr: 'Données et confidentialité',
        es: 'Datos y privacidad',
        tr: 'Veri ve Gizlilik',
        hi: 'Data & Privacy',
      );

  String get privateRecords => _v(
        en: 'Private Records',
        ur: 'Private Records',
        ar: 'سجلات خاصة',
        fa: 'رکوردهای خصوصی',
        de: 'Private Einträge',
        zh: '私密记录',
        fr: 'Enregistrements privés',
        es: 'Registros privados',
        tr: 'Özel Kayıtlar',
        hi: 'Private Records',
      );

  String get privateRecordsSubtitle => _v(
        en: 'Your finance data is visible only to your account',
        ur: 'آپ کا finance data صرف آپ کے account کو visible ہے',
        ar: 'بياناتك المالية مرئية فقط لحسابك',
        fa: 'داده مالی شما فقط برای حساب شما قابل مشاهده است',
        de: 'Ihre Finanzdaten sind nur für Ihr Konto sichtbar',
        zh: '你的财务数据仅对你的账户可见',
        fr: 'Vos données financières ne sont visibles que par votre compte',
        es: 'Tus datos financieros solo son visibles para tu cuenta',
        tr: 'Finans verileriniz yalnızca hesabınıza görünür',
        hi: 'आपका finance data केवल आपके account को visible है',
      );

  String get privateRecordsMessage => _v(
        en:
            'SmartSpend AI stores your records under your signed-in account. Other users cannot view your personal finance data.',
        ur:
            'SmartSpend AI آپ کے records signed-in account کے تحت store کرتا ہے۔ Other users آپ کا personal finance data نہیں دیکھ سکتے۔',
        ar:
            'يحفظ SmartSpend AI سجلاتك تحت حسابك المسجل. لا يمكن للمستخدمين الآخرين رؤية بياناتك المالية.',
        fa:
            'SmartSpend AI رکوردهای شما را زیر حساب واردشده ذخیره می‌کند. کاربران دیگر داده مالی شما را نمی‌بینند.',
        de:
            'SmartSpend AI speichert Daten unter Ihrem Konto. Andere Nutzer können sie nicht sehen.',
        zh: 'SmartSpend AI 将记录保存在你的登录账户下。其他用户无法查看。',
        fr:
            'SmartSpend AI stocke vos données sous votre compte. Les autres utilisateurs ne peuvent pas les voir.',
        es:
            'SmartSpend AI guarda tus registros bajo tu cuenta. Otros usuarios no pueden verlos.',
        tr:
            'SmartSpend AI kayıtlarınızı hesabınız altında saklar. Diğer kullanıcılar göremez.',
        hi:
            'SmartSpend AI आपके records signed-in account में store करता है। Other users नहीं देख सकते।',
      );

  String get cloudSync => _v(
        en: 'Cloud Sync',
        ur: 'Cloud Sync',
        ar: 'مزامنة السحابة',
        fa: 'همگام‌سازی ابری',
        de: 'Cloud-Sync',
        zh: '云同步',
        fr: 'Synchronisation cloud',
        es: 'Sincronización en nube',
        tr: 'Bulut Senkronizasyonu',
        hi: 'Cloud Sync',
      );

  String get cloudSyncSubtitle => _v(
        en: 'Your records sync securely across sessions',
        ur: 'آپ کے records sessions میں securely sync ہوتے ہیں',
        ar: 'تتم مزامنة سجلاتك بأمان عبر الجلسات',
        fa: 'رکوردهای شما بین نشست‌ها امن همگام می‌شوند',
        de: 'Ihre Einträge werden sicher synchronisiert',
        zh: '你的记录会在会话间安全同步',
        fr: 'Vos enregistrements se synchronisent en sécurité',
        es: 'Tus registros se sincronizan de forma segura',
        tr: 'Kayıtlarınız güvenli şekilde senkronize olur',
        hi: 'आपके records securely sync होते हैं',
      );

  String get cloudSyncMessage => _v(
        en:
            'Your records are saved online so they can be loaded again when you sign in from the same account.',
        ur:
            'آپ کے records online save ہوتے ہیں تاکہ same account سے sign in کرنے پر دوبارہ load ہو سکیں۔',
        ar:
            'يتم حفظ سجلاتك عبر الإنترنت حتى يمكن تحميلها عند تسجيل الدخول من نفس الحساب.',
        fa:
            'رکوردهای شما آنلاین ذخیره می‌شوند تا با همان حساب دوباره بارگذاری شوند.',
        de: 'Ihre Daten werden online gespeichert und beim Login erneut geladen.',
        zh: '你的记录在线保存，因此可在同一账户登录时重新加载。',
        fr:
            'Vos données sont enregistrées en ligne et rechargées avec le même compte.',
        es: 'Tus registros se guardan online y se cargan con la misma cuenta.',
        tr: 'Kayıtlarınız çevrim içi saklanır ve aynı hesapla yüklenir.',
        hi: 'Records online save होते हैं और same account से दोबारा load होते हैं।',
      );

  String get reportsExport => _v(
        en: 'Reports & Export',
        ur: 'Reports & Export',
        ar: 'التقارير والتصدير',
        fa: 'گزارش‌ها و خروجی',
        de: 'Berichte & Export',
        zh: '报告与导出',
        fr: 'Rapports et export',
        es: 'Informes y exportación',
        tr: 'Raporlar ve Dışa Aktarma',
        hi: 'Reports & Export',
      );

  String get reportsExportSubtitle => _v(
        en: 'Preview, print, or export monthly PDF reports',
        ur: 'Monthly PDF reports preview، print یا export کریں',
        ar: 'معاينة أو طباعة أو تصدير تقارير PDF الشهرية',
        fa: 'گزارش‌های PDF ماهانه را پیش‌نمایش، چاپ یا خروجی بگیرید',
        de: 'Monatliche PDF-Berichte anzeigen, drucken oder exportieren',
        zh: '预览、打印或导出月度 PDF 报告',
        fr: 'Prévisualisez, imprimez ou exportez les rapports PDF mensuels',
        es: 'Previsualiza, imprime o exporta informes PDF mensuales',
        tr: 'Aylık PDF raporları önizle, yazdır veya dışa aktar',
        hi: 'Monthly PDF reports preview, print या export करें',
      );

  String get manageStoredData => _v(
        en: 'Manage Stored Data',
        ur: 'Stored Data Manage کریں',
        ar: 'إدارة البيانات المخزنة',
        fa: 'مدیریت داده ذخیره‌شده',
        de: 'Gespeicherte Daten verwalten',
        zh: '管理已存数据',
        fr: 'Gérer les données stockées',
        es: 'Gestionar datos guardados',
        tr: 'Saklanan Verileri Yönet',
        hi: 'Stored Data Manage करें',
      );

  String get clearAllTransactions => _v(
        en: 'Clear All Transactions',
        ur: 'تمام Transactions صاف کریں',
        ar: 'مسح كل المعاملات',
        fa: 'پاک کردن همه تراکنش‌ها',
        de: 'Alle Transaktionen löschen',
        zh: '清除所有交易',
        fr: 'Effacer toutes les transactions',
        es: 'Borrar todas las transacciones',
        tr: 'Tüm İşlemleri Temizle',
        hi: 'सभी Transactions साफ करें',
      );

  String get clearAllTransactionsSubtitle => _v(
        en: 'Permanently delete all income and expense records',
        ur: 'تمام income اور expense records permanently delete کریں',
        ar: 'حذف كل سجلات الدخل والمصروفات نهائياً',
        fa: 'حذف دائمی همه رکوردهای درآمد و هزینه',
        de: 'Alle Einnahmen- und Ausgabeneinträge dauerhaft löschen',
        zh: '永久删除所有收入和支出记录',
        fr: 'Supprimer définitivement tous les revenus et dépenses',
        es: 'Eliminar permanentemente ingresos y gastos',
        tr: 'Tüm gelir ve gider kayıtlarını kalıcı sil',
        hi: 'सभी income और expense records permanently delete करें',
      );

  String get clearCurrentBudget => _v(
        en: 'Clear Current Budget',
        ur: 'Current Budget صاف کریں',
        ar: 'مسح الميزانية الحالية',
        fa: 'پاک کردن بودجه فعلی',
        de: 'Aktuelles Budget löschen',
        zh: '清除当前预算',
        fr: 'Effacer le budget actuel',
        es: 'Borrar presupuesto actual',
        tr: 'Mevcut Bütçeyi Temizle',
        hi: 'Current Budget साफ करें',
      );

  String get clearCurrentBudgetSubtitle => _v(
        en: 'Remove this month’s budget limit only',
        ur: 'صرف اس ماہ کی budget limit remove کریں',
        ar: 'إزالة حد ميزانية هذا الشهر فقط',
        fa: 'فقط حد بودجه این ماه را حذف کنید',
        de: 'Nur das Budgetlimit dieses Monats entfernen',
        zh: '仅移除本月预算限额',
        fr: 'Supprimer uniquement la limite de ce mois',
        es: 'Eliminar solo el límite de este mes',
        tr: 'Yalnızca bu ayın bütçe limitini kaldır',
        hi: 'सिर्फ इस महीने की budget limit remove करें',
      );

  String get resetAppData => _v(
        en: 'Reset App Data',
        ur: 'App Data Reset کریں',
        ar: 'إعادة تعيين بيانات التطبيق',
        fa: 'بازنشانی داده‌های برنامه',
        de: 'App-Daten zurücksetzen',
        zh: '重置应用数据',
        fr: 'Réinitialiser les données',
        es: 'Restablecer datos',
        tr: 'Uygulama Verilerini Sıfırla',
        hi: 'App Data Reset करें',
      );

  String get resetAppDataSubtitle => _v(
        en: 'Delete all transactions and all saved budgets permanently',
        ur: 'تمام transactions اور saved budgets permanently delete کریں',
        ar: 'حذف كل المعاملات والميزانيات المحفوظة نهائياً',
        fa: 'حذف دائمی همه تراکنش‌ها و بودجه‌های ذخیره‌شده',
        de: 'Alle Transaktionen und Budgets dauerhaft löschen',
        zh: '永久删除所有交易和预算',
        fr: 'Supprimer définitivement transactions et budgets',
        es: 'Eliminar todas las transacciones y presupuestos',
        tr: 'Tüm işlemleri ve bütçeleri kalıcı sil',
        hi: 'सभी transactions और saved budgets permanently delete करें',
      );

  String get appInformation => _v(
        en: 'App Information',
        ur: 'App Information',
        ar: 'معلومات التطبيق',
        fa: 'اطلاعات برنامه',
        de: 'App-Informationen',
        zh: '应用信息',
        fr: 'Informations de l’application',
        es: 'Información de la app',
        tr: 'Uygulama Bilgisi',
        hi: 'App Information',
      );

  String get appInfoSubtitle => _v(
        en: 'Personal finance tracking and spending insights',
        ur: 'Personal finance tracking اور spending insights',
        ar: 'تتبع التمويل الشخصي ورؤى الإنفاق',
        fa: 'پیگیری مالی شخصی و بینش هزینه',
        de: 'Persönliche Finanzverfolgung und Ausgabeneinblicke',
        zh: '个人财务跟踪和支出洞察',
        fr: 'Suivi financier personnel et aperçus',
        es: 'Seguimiento financiero e insights',
        tr: 'Kişisel finans takibi ve harcama içgörüleri',
        hi: 'Personal finance tracking और spending insights',
      );

  String get appInfoMessage => _v(
        en:
            'SmartSpend AI helps users track income, expenses, budgets, savings goals, recurring bills, analytics, reports, receipt scanning, and currency conversion in one app.',
        ur:
            'SmartSpend AI users کو income، expenses، budgets، savings goals، recurring bills، analytics، reports، receipt scanning اور currency conversion ایک app میں track کرنے میں مدد دیتا ہے۔',
        ar:
            'يساعد SmartSpend AI المستخدمين على تتبع الدخل والمصروفات والميزانيات والأهداف والفواتير والتحليلات والتقارير ومسح الإيصالات وتحويل العملات في تطبيق واحد.',
        fa:
            'SmartSpend AI به کاربران کمک می‌کند درآمد، هزینه، بودجه، اهداف، قبض‌ها، تحلیل‌ها، گزارش‌ها، اسکن رسید و تبدیل ارز را در یک برنامه پیگیری کنند.',
        de:
            'SmartSpend AI hilft bei Einnahmen, Ausgaben, Budgets, Sparzielen, Rechnungen, Analysen, Berichten, Belegscan und Währungsumrechnung.',
        zh:
            'SmartSpend AI 帮助用户在一个应用中跟踪收入、支出、预算、储蓄目标、周期账单、分析、报告、收据扫描和货币转换。',
        fr:
            'SmartSpend AI aide à suivre revenus, dépenses, budgets, objectifs, factures, analyses, rapports, reçus et devises.',
        es:
            'SmartSpend AI ayuda a gestionar ingresos, gastos, presupuestos, metas, facturas, analíticas, informes, recibos y divisas.',
        tr:
            'SmartSpend AI gelir, gider, bütçe, hedef, fatura, analiz, rapor, fiş tarama ve döviz dönüşümünü tek uygulamada takip etmeye yardımcı olur.',
        hi:
            'SmartSpend AI income, expenses, budgets, savings goals, recurring bills, analytics, reports, receipt scanning और currency conversion track करने में मदद करता है।',
      );

  String get currentFeatures => _v(
        en: 'Current Features',
        ur: 'Current Features',
        ar: 'الميزات الحالية',
        fa: 'ویژگی‌های فعلی',
        de: 'Aktuelle Funktionen',
        zh: '当前功能',
        fr: 'Fonctionnalités actuelles',
        es: 'Funciones actuales',
        tr: 'Mevcut Özellikler',
        hi: 'Current Features',
      );

  String get currentFeaturesSubtitle => _v(
        en: 'Expenses, budgets, savings goals, recurring bills, analytics',
        ur: 'Expenses، budgets، savings goals، recurring bills، analytics',
        ar: 'المصروفات والميزانيات وأهداف الادخار والفواتير والتحليلات',
        fa: 'هزینه‌ها، بودجه‌ها، اهداف پس‌انداز، قبض‌ها و تحلیل‌ها',
        de: 'Ausgaben, Budgets, Sparziele, Rechnungen, Analysen',
        zh: '支出、预算、储蓄目标、账单、分析',
        fr: 'Dépenses, budgets, objectifs, factures, analyses',
        es: 'Gastos, presupuestos, metas, facturas, analíticas',
        tr: 'Giderler, bütçeler, hedefler, faturalar, analizler',
        hi: 'Expenses, budgets, savings goals, recurring bills, analytics',
      );

  String get currentFeaturesMessage => _v(
        en:
            'Completed modules include authentication, email verification, expense tracking, income tracking, edit/delete records, history filters, analytics, currency conversion, budgeting, savings goals, recurring bills, profile, settings, receipt scanner, PDF reports, and data management.',
        ur:
            'Completed modules میں authentication، email verification، expense tracking، income tracking، edit/delete records، history filters، analytics، currency conversion، budgeting، savings goals، recurring bills، profile، settings، receipt scanner، PDF reports اور data management شامل ہیں۔',
        ar:
            'تشمل الوحدات المكتملة المصادقة، توثيق البريد، تتبع الدخل والمصروفات، تعديل وحذف السجلات، الفلاتر، التحليلات، تحويل العملات، الميزانية، الأهداف، الفواتير، الملف الشخصي، الإعدادات، ماسح الإيصالات، تقارير PDF، وإدارة البيانات.',
        fa:
            'ماژول‌های کامل شامل احراز هویت، تأیید ایمیل، پیگیری درآمد و هزینه، ویرایش/حذف، فیلترها، تحلیل‌ها، تبدیل ارز، بودجه، اهداف، قبض‌ها، پروفایل، تنظیمات، اسکن رسید، گزارش PDF و مدیریت داده است.',
        de:
            'Abgeschlossene Module: Authentifizierung, E-Mail-Verifizierung, Einnahmen/Ausgaben, Bearbeiten/Löschen, Filter, Analysen, Währung, Budget, Sparziele, Rechnungen, Profil, Einstellungen, Belegscanner, PDF-Berichte und Datenverwaltung.',
        zh:
            '已完成模块包括认证、邮箱验证、收入支出跟踪、编辑/删除、历史筛选、分析、货币转换、预算、储蓄目标、周期账单、资料、设置、收据扫描、PDF 报告和数据管理。',
        fr:
            'Les modules terminés incluent authentification, vérification e-mail, revenus, dépenses, édition/suppression, filtres, analyses, devises, budget, objectifs, factures, profil, paramètres, scanner, PDF et données.',
        es:
            'Los módulos completados incluyen autenticación, verificación, ingresos, gastos, edición/borrado, filtros, analíticas, divisas, presupuesto, metas, facturas, perfil, ajustes, recibos, PDF y datos.',
        tr:
            'Tamamlanan modüller: kimlik doğrulama, e-posta doğrulama, gelir/gider takibi, düzenleme/silme, filtreler, analiz, döviz, bütçe, hedefler, faturalar, profil, ayarlar, fiş tarama, PDF raporları ve veri yönetimi.',
        hi:
            'Completed modules में authentication, email verification, expense/income tracking, edit/delete, filters, analytics, currency conversion, budgeting, savings goals, recurring bills, profile, settings, receipt scanner, PDF reports और data management शामिल हैं।',
      );

  String get active => _v(en: 'Active', ur: 'Active', ar: 'نشط', fa: 'فعال', de: 'Aktiv', zh: '启用', fr: 'Actif', es: 'Activo', tr: 'Aktif', hi: 'Active');
  String get off => _v(en: 'Off', ur: 'Off', ar: 'إيقاف', fa: 'خاموش', de: 'Aus', zh: '关闭', fr: 'Désactivé', es: 'Apagado', tr: 'Kapalı', hi: 'Off');
  String get on => _v(en: 'On', ur: 'On', ar: 'تشغيل', fa: 'روشن', de: 'Ein', zh: '开启', fr: 'Activé', es: 'Encendido', tr: 'Açık', hi: 'On');
  String get enabled => _v(en: 'Enabled', ur: 'Enabled', ar: 'مفعل', fa: 'فعال‌شده', de: 'Aktiviert', zh: '已启用', fr: 'Activé', es: 'Habilitado', tr: 'Etkin', hi: 'Enabled');
  String get verified => _v(en: 'Verified', ur: 'ویریفائیڈ', ar: 'موثق', fa: 'تأیید شده', de: 'Verifiziert', zh: '已验证', fr: 'Vérifié', es: 'Verificado', tr: 'Doğrulandı', hi: 'सत्यापित');
  String get pending => _v(en: 'Pending', ur: 'پینڈنگ', ar: 'معلق', fa: 'در انتظار', de: 'Ausstehend', zh: '待处理', fr: 'En attente', es: 'Pendiente', tr: 'Beklemede', hi: 'लंबित');
  String get email => _v(en: 'Email', ur: 'ای میل', ar: 'البريد الإلكتروني', fa: 'ایمیل', de: 'E-Mail', zh: '邮箱', fr: 'E-mail', es: 'Correo', tr: 'E-posta', hi: 'Email');
  String get noEmailAvailable => _v(en: 'No email available', ur: 'کوئی email دستیاب نہیں', ar: 'لا يوجد بريد إلكتروني', fa: 'ایمیلی موجود نیست', de: 'Keine E-Mail verfügbar', zh: '无可用邮箱', fr: 'Aucun e-mail disponible', es: 'No hay correo disponible', tr: 'E-posta yok', hi: 'कोई email उपलब्ध नहीं');

  String get clearAllTransactionsQuestion => _v(en: 'Clear All Transactions?', ur: 'تمام Transactions صاف کریں؟', ar: 'مسح كل المعاملات؟', fa: 'همه تراکنش‌ها پاک شوند؟', de: 'Alle Transaktionen löschen?', zh: '清除所有交易？', fr: 'Effacer toutes les transactions ?', es: '¿Borrar todas las transacciones?', tr: 'Tüm işlemler temizlensin mi?', hi: 'सभी Transactions साफ करें?');
  String get clearAllTransactionsMessage => _v(en: 'This will permanently delete all income and expense records from your account. This action cannot be undone.', ur: 'یہ آپ کے account سے تمام income اور expense records permanently delete کر دے گا۔ یہ action واپس نہیں ہو سکتا۔', ar: 'سيحذف هذا كل سجلات الدخل والمصروفات نهائياً من حسابك. لا يمكن التراجع.', fa: 'این همه رکوردهای درآمد و هزینه را برای همیشه حذف می‌کند. قابل بازگشت نیست.', de: 'Dies löscht alle Einnahmen- und Ausgabeneinträge dauerhaft. Nicht rückgängig machbar.', zh: '这将永久删除账户中的所有收入和支出记录。无法撤销。', fr: 'Cela supprimera définitivement tous les revenus et dépenses. Action irréversible.', es: 'Esto eliminará permanentemente todos los ingresos y gastos. No se puede deshacer.', tr: 'Bu tüm gelir ve gider kayıtlarını kalıcı siler. Geri alınamaz.', hi: 'यह account से सभी income और expense records permanently delete करेगा। वापस नहीं होगा।');
  String get clearTransactions => _v(en: 'Clear Transactions', ur: 'Transactions صاف کریں', ar: 'مسح المعاملات', fa: 'پاک کردن تراکنش‌ها', de: 'Transaktionen löschen', zh: '清除交易', fr: 'Effacer les transactions', es: 'Borrar transacciones', tr: 'İşlemleri Temizle', hi: 'Transactions साफ करें');
  String get deletingTransactions => _v(en: 'Deleting transactions...', ur: 'Transactions delete ہو رہی ہیں...', ar: 'جارٍ حذف المعاملات...', fa: 'در حال حذف تراکنش‌ها...', de: 'Transaktionen werden gelöscht...', zh: '正在删除交易...', fr: 'Suppression des transactions...', es: 'Eliminando transacciones...', tr: 'İşlemler siliniyor...', hi: 'Transactions delete हो रही हैं...');
  String transactionsDeleted(int count) => _v(en: '$count transaction records deleted successfully.', ur: '$count transaction records کامیابی سے delete ہو گئے۔', ar: 'تم حذف $count سجلات معاملات بنجاح.', fa: '$count رکورد تراکنش با موفقیت حذف شد.', de: '$count Transaktionseinträge erfolgreich gelöscht.', zh: '已成功删除 $count 条交易记录。', fr: '$count transactions supprimées avec succès.', es: '$count registros eliminados correctamente.', tr: '$count işlem kaydı başarıyla silindi.', hi: '$count transaction records successfully delete हो गए।');

  String get clearCurrentBudgetQuestion => _v(en: 'Clear Current Budget?', ur: 'Current Budget صاف کریں؟', ar: 'مسح الميزانية الحالية؟', fa: 'بودجه فعلی پاک شود؟', de: 'Aktuelles Budget löschen?', zh: '清除当前预算？', fr: 'Effacer le budget actuel ?', es: '¿Borrar presupuesto actual?', tr: 'Mevcut bütçe temizlensin mi?', hi: 'Current Budget साफ करें?');
  String get clearCurrentBudgetMessage => _v(en: 'This will remove only your current month budget. Your transactions will not be deleted.', ur: 'یہ صرف current month budget remove کرے گا۔ Transactions delete نہیں ہوں گی۔', ar: 'سيزيل هذا ميزانية الشهر الحالي فقط. لن يتم حذف المعاملات.', fa: 'این فقط بودجه ماه جاری را حذف می‌کند. تراکنش‌ها حذف نمی‌شوند.', de: 'Dies entfernt nur das Budget des aktuellen Monats. Transaktionen bleiben.', zh: '这只会移除当前月份预算，不会删除交易。', fr: 'Cela supprime seulement le budget du mois actuel. Les transactions restent.', es: 'Solo elimina el presupuesto actual. Las transacciones no se borran.', tr: 'Yalnızca mevcut ay bütçesini kaldırır. İşlemler silinmez.', hi: 'यह सिर्फ current month budget remove करेगा। Transactions delete नहीं होंगी।');
  String get clearBudget => _v(en: 'Clear Budget', ur: 'Budget صاف کریں', ar: 'مسح الميزانية', fa: 'پاک کردن بودجه', de: 'Budget löschen', zh: '清除预算', fr: 'Effacer le budget', es: 'Borrar presupuesto', tr: 'Bütçeyi Temizle', hi: 'Budget साफ करें');
  String get deletingCurrentBudget => _v(en: 'Deleting current budget...', ur: 'Current budget delete ہو رہا ہے...', ar: 'جارٍ حذف الميزانية الحالية...', fa: 'در حال حذف بودجه فعلی...', de: 'Aktuelles Budget wird gelöscht...', zh: '正在删除当前预算...', fr: 'Suppression du budget actuel...', es: 'Eliminando presupuesto actual...', tr: 'Mevcut bütçe siliniyor...', hi: 'Current budget delete हो रहा है...');
  String get currentBudgetCleared => _v(en: 'Current month budget cleared successfully.', ur: 'Current month budget کامیابی سے clear ہو گیا۔', ar: 'تم مسح ميزانية الشهر الحالي بنجاح.', fa: 'بودجه ماه جاری با موفقیت پاک شد.', de: 'Aktuelles Monatsbudget erfolgreich gelöscht.', zh: '当前月份预算已成功清除。', fr: 'Budget du mois actuel effacé.', es: 'Presupuesto del mes actual borrado.', tr: 'Mevcut ay bütçesi temizlendi.', hi: 'Current month budget successfully clear हो गया।');

  String get resetAppDataQuestion => _v(en: 'Reset App Data?', ur: 'App Data Reset کریں؟', ar: 'إعادة تعيين بيانات التطبيق؟', fa: 'داده‌های برنامه بازنشانی شود؟', de: 'App-Daten zurücksetzen?', zh: '重置应用数据？', fr: 'Réinitialiser les données ?', es: '¿Restablecer datos?', tr: 'Uygulama verileri sıfırlansın mı?', hi: 'App Data Reset करें?');
  String get resetAppDataMessage => _v(en: 'This will permanently delete all transactions and all saved budgets from your account. Your login account, settings, savings goals, and recurring bills will remain active. This action cannot be undone.', ur: 'یہ تمام transactions اور saved budgets permanently delete کرے گا۔ Login account، settings، savings goals اور recurring bills active رہیں گے۔ یہ action واپس نہیں ہو سکتا۔', ar: 'سيحذف هذا كل المعاملات والميزانيات المحفوظة نهائياً. سيظل الحساب والإعدادات والأهداف والفواتير نشطة. لا يمكن التراجع.', fa: 'این همه تراکنش‌ها و بودجه‌های ذخیره‌شده را حذف می‌کند. حساب، تنظیمات، اهداف و قبض‌ها فعال می‌مانند. قابل بازگشت نیست.', de: 'Dies löscht alle Transaktionen und Budgets dauerhaft. Konto, Einstellungen, Sparziele und Rechnungen bleiben aktiv. Nicht rückgängig machbar.', zh: '这将永久删除所有交易和预算。登录账户、设置、目标和周期账单仍保留。无法撤销。', fr: 'Cela supprimera transactions et budgets. Compte, paramètres, objectifs et factures resteront actifs. Irréversible.', es: 'Esto eliminará transacciones y presupuestos. Cuenta, ajustes, metas y facturas seguirán activos. No se puede deshacer.', tr: 'Bu tüm işlemleri ve bütçeleri siler. Hesap, ayarlar, hedefler ve faturalar aktif kalır. Geri alınamaz.', hi: 'यह all transactions और saved budgets permanently delete करेगा। Login account, settings, goals और recurring bills active रहेंगे। वापस नहीं होगा।');
  String get resetData => _v(en: 'Reset Data', ur: 'Data Reset کریں', ar: 'إعادة تعيين البيانات', fa: 'بازنشانی داده', de: 'Daten zurücksetzen', zh: '重置数据', fr: 'Réinitialiser', es: 'Restablecer datos', tr: 'Verileri Sıfırla', hi: 'Data Reset करें');
  String get resettingAppData => _v(en: 'Resetting app data...', ur: 'App data reset ہو رہا ہے...', ar: 'جارٍ إعادة تعيين بيانات التطبيق...', fa: 'در حال بازنشانی داده‌های برنامه...', de: 'App-Daten werden zurückgesetzt...', zh: '正在重置应用数据...', fr: 'Réinitialisation des données...', es: 'Restableciendo datos...', tr: 'Uygulama verileri sıfırlanıyor...', hi: 'App data reset हो रहा है...');

  String appDataResetComplete({
    required int transactions,
    required int budgets,
  }) =>
      _v(
        en:
            'App data reset complete. $transactions transactions and $budgets budgets deleted.',
        ur:
            'App data reset complete۔ $transactions transactions اور $budgets budgets delete ہو گئے۔',
        ar:
            'اكتملت إعادة التعيين. تم حذف $transactions معاملات و $budgets ميزانيات.',
        fa:
            'بازنشانی کامل شد. $transactions تراکنش و $budgets بودجه حذف شد.',
        de:
            'App-Daten zurückgesetzt. $transactions Transaktionen und $budgets Budgets gelöscht.',
        zh: '应用数据重置完成。已删除 $transactions 条交易和 $budgets 个预算。',
        fr:
            'Réinitialisation terminée. $transactions transactions et $budgets budgets supprimés.',
        es:
            'Restablecimiento completo. $transactions transacciones y $budgets presupuestos eliminados.',
        tr:
            'Sıfırlama tamamlandı. $transactions işlem ve $budgets bütçe silindi.',
        hi:
            'App data reset complete। $transactions transactions और $budgets budgets delete हो गए।',
      );

  String get cancel => _v(en: 'Cancel', ur: 'منسوخ', ar: 'إلغاء', fa: 'لغو', de: 'Abbrechen', zh: '取消', fr: 'Annuler', es: 'Cancelar', tr: 'İptal', hi: 'रद्द करें');
  String get ok => _v(en: 'OK', ur: 'ٹھیک ہے', ar: 'حسناً', fa: 'باشه', de: 'OK', zh: '确定', fr: 'OK', es: 'OK', tr: 'Tamam', hi: 'ठीक है');

  String currencyName(String currency) {
    switch (currency) {
      case 'PKR':
        return _v(en: 'Pakistani Rupee', ur: 'پاکستانی روپیہ', ar: 'روبية باكستانية', fa: 'روپیه پاکستان', de: 'Pakistanische Rupie', zh: '巴基斯坦卢比', fr: 'Roupie pakistanaise', es: 'Rupia pakistaní', tr: 'Pakistan Rupisi', hi: 'पाकिस्तानी रुपया');
      case 'USD':
        return _v(en: 'US Dollar', ur: 'امریکی ڈالر', ar: 'دولار أمريكي', fa: 'دلار آمریکا', de: 'US-Dollar', zh: '美元', fr: 'Dollar américain', es: 'Dólar estadounidense', tr: 'ABD Doları', hi: 'अमेरिकी डॉलर');
      case 'GBP':
        return _v(en: 'British Pound', ur: 'برطانوی پاؤنڈ', ar: 'جنيه إسترليني', fa: 'پوند بریتانیا', de: 'Britisches Pfund', zh: '英镑', fr: 'Livre sterling', es: 'Libra esterlina', tr: 'İngiliz Sterlini', hi: 'ब्रिटिश पाउंड');
      case 'EUR':
        return _v(en: 'Euro', ur: 'یورو', ar: 'يورو', fa: 'یورو', de: 'Euro', zh: '欧元', fr: 'Euro', es: 'Euro', tr: 'Euro', hi: 'यूरो');
      case 'AED':
        return _v(en: 'UAE Dirham', ur: 'یو اے ای درہم', ar: 'درهم إماراتي', fa: 'درهم امارات', de: 'VAE-Dirham', zh: '阿联酋迪拉姆', fr: 'Dirham des EAU', es: 'Dírham de EAU', tr: 'BAE Dirhemi', hi: 'UAE दिरहम');
      case 'SAR':
        return _v(en: 'Saudi Riyal', ur: 'سعودی ریال', ar: 'ريال سعودي', fa: 'ریال سعودی', de: 'Saudi-Riyal', zh: '沙特里亚尔', fr: 'Riyal saoudien', es: 'Riyal saudí', tr: 'Suudi Riyali', hi: 'सऊदी रियाल');
      case 'INR':
        return _v(en: 'Indian Rupee', ur: 'بھارتی روپیہ', ar: 'روبية هندية', fa: 'روپیه هند', de: 'Indische Rupie', zh: '印度卢比', fr: 'Roupie indienne', es: 'Rupia india', tr: 'Hindistan Rupisi', hi: 'भारतीय रुपया');
      case 'CAD':
        return _v(en: 'Canadian Dollar', ur: 'کینیڈین ڈالر', ar: 'دولار كندي', fa: 'دلار کانادا', de: 'Kanadischer Dollar', zh: '加元', fr: 'Dollar canadien', es: 'Dólar canadiense', tr: 'Kanada Doları', hi: 'कनाडाई डॉलर');
      case 'AUD':
        return _v(en: 'Australian Dollar', ur: 'آسٹریلین ڈالر', ar: 'دولار أسترالي', fa: 'دلار استرالیا', de: 'Australischer Dollar', zh: '澳元', fr: 'Dollar australien', es: 'Dólar australiano', tr: 'Avustralya Doları', hi: 'ऑस्ट्रेलियाई डॉलर');
      case 'TRY':
        return _v(en: 'Turkish Lira', ur: 'ترکش لیرا', ar: 'ليرة تركية', fa: 'لیر ترکیه', de: 'Türkische Lira', zh: '土耳其里拉', fr: 'Livre turque', es: 'Lira turca', tr: 'Türk Lirası', hi: 'तुर्की लीरा');
      default:
        return currency;
    }
  }

  String languageName(String languageCode) {
    switch (languageCode) {
      case 'ur':
        return code == 'ur' ? 'اردو' : 'Urdu';
      case 'ar':
        return code == 'ar' ? 'العربية' : 'Arabic';
      case 'fa':
        return code == 'fa' ? 'فارسی' : 'Persian';
      case 'de':
        return code == 'de' ? 'Deutsch' : 'German';
      case 'zh':
        return code == 'zh' ? '中文' : 'Chinese';
      case 'fr':
        return code == 'fr' ? 'Français' : 'French';
      case 'es':
        return code == 'es' ? 'Español' : 'Spanish';
      case 'tr':
        return code == 'tr' ? 'Türkçe' : 'Turkish';
      case 'hi':
        return code == 'hi' ? 'हिन्दी' : 'Hindi';
      case 'en':
      default:
        return 'English';
    }
  }

  String languageChanged(String languageName) {
    return _v(
      en: 'Language changed to $languageName.',
      ur: 'زبان $languageName میں تبدیل ہو گئی۔',
      ar: 'تم تغيير اللغة إلى $languageName.',
      fa: 'زبان به $languageName تغییر کرد.',
      de: 'Sprache wurde auf $languageName geändert.',
      zh: '语言已更改为 $languageName。',
      fr: 'La langue a été changée en $languageName.',
      es: 'El idioma se cambió a $languageName.',
      tr: 'Dil $languageName olarak değiştirildi.',
      hi: 'भाषा $languageName में बदल दी गई।',
    );
  }
}

class _ResetDataResult {
  final int deletedTransactions;
  final int deletedBudgets;

  const _ResetDataResult({
    required this.deletedTransactions,
    required this.deletedBudgets,
  });
}

class _SettingsHeaderCard extends StatelessWidget {
  final String email;
  final bool emailVerified;
  final String signInMethod;
  final String baseCurrency;
  final String appSettingsText;
  final String verifiedText;
  final String pendingText;

  const _SettingsHeaderCard({
    required this.email,
    required this.emailVerified,
    required this.signInMethod,
    required this.baseCurrency,
    required this.appSettingsText,
    required this.verifiedText,
    required this.pendingText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0F766E),
            Color(0xFF14B8A6),
            Color(0xFF2563EB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.24),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -40,
            end: -32,
            child: Container(
              height: 124,
              width: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.11),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -42,
            start: -34,
            child: Container(
              height: 98,
              width: 98,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 430;

                  final icon = Container(
                    height: 64,
                    width: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.settings_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  );

                  final titleBlock = Column(
                    crossAxisAlignment: isNarrow
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        appSettingsText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.76),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        icon,
                        const SizedBox(height: 16),
                        titleBlock,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      icon,
                      const SizedBox(width: 16),
                      Expanded(child: titleBlock),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderChip(
                    text: emailVerified ? verifiedText : pendingText,
                    icon: emailVerified
                        ? Icons.verified_rounded
                        : Icons.schedule_rounded,
                  ),
                  _HeaderChip(
                    text: signInMethod,
                    icon: Icons.login_rounded,
                  ),
                  _HeaderChip(
                    text: baseCurrency,
                    icon: Icons.payments_rounded,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final String text;
  final IconData icon;

  const _HeaderChip({
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withOpacity(0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 5,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailingText;
  final IconData? trailingIcon;
  final VoidCallback? onTap;
  final bool showDivider;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailingText,
    this.trailingIcon,
    this.onTap,
    this.showDivider = true,
  });

  @override
  State<_SettingsTile> createState() => _SettingsTileState();
}

class _SettingsTileState extends State<_SettingsTile> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isInteractive = widget.onTap != null;

    final backgroundColor = _isHovered && isInteractive
        ? colorScheme.primary.withOpacity(0.045)
        : Colors.transparent;

    final scale = !isInteractive
        ? 1.0
        : _isPressed
            ? 0.992
            : _isHovered
                ? 1.004
                : 1.0;

    return Column(
      children: [
        MouseRegion(
          cursor: isInteractive
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) {
            if (!isInteractive) return;
            setState(() => _isHovered = true);
          },
          onExit: (_) {
            if (!isInteractive) return;
            setState(() {
              _isHovered = false;
              _isPressed = false;
            });
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: isInteractive
                ? (_) => setState(() => _isPressed = true)
                : null,
            onTapCancel: isInteractive
                ? () => setState(() => _isPressed = false)
                : null,
            onTapUp: isInteractive
                ? (_) => setState(() => _isPressed = false)
                : null,
            child: AnimatedScale(
              scale: scale,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        widget.icon,
                        color: colorScheme.primary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              height: 1.35,
                              fontSize: 12.5,
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (widget.trailingText != null)
                      Container(
                        constraints: const BoxConstraints(
                          maxWidth: 118,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: colorScheme.primary.withOpacity(0.12),
                          ),
                        ),
                        child: Text(
                          widget.trailingText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      )
                    else
                      Icon(
                        widget.trailingIcon ?? Icons.chevron_right_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.showDivider)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 68),
            child: Divider(
              height: 1,
              color: colorScheme.outlineVariant.withOpacity(0.55),
            ),
          ),
      ],
    );
  }
}
