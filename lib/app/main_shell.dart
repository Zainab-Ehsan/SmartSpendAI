import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_routes.dart';
import '../core/localization/app_language_provider.dart';

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({
    super.key,
    required this.child,
  });

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;

    if (location.startsWith(AppRoutes.expenseHistory)) {
      return 1;
    }

    if (location.startsWith(AppRoutes.addExpense) ||
        location.startsWith(AppRoutes.editExpense)) {
      return 2;
    }

    if (location.startsWith(AppRoutes.currencyExchange)) {
      return 3;
    }

    if (location.startsWith(AppRoutes.settings) ||
        location.startsWith(AppRoutes.profile)) {
      return 4;
    }

    return 0;
  }

  void _onItemTapped(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.dashboard);
        break;
      case 1:
        context.go(AppRoutes.expenseHistory);
        break;
      case 2:
        context.go(AppRoutes.addExpense);
        break;
      case 3:
        context.go(AppRoutes.currencyExchange);
        break;
      case 4:
        context.go(AppRoutes.settings);
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = _calculateSelectedIndex(context);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _ShellTexts(languageCode);

    return Scaffold(
      body: child,
      bottomNavigationBar: SafeArea(
        top: false,
        child: NavigationBar(
          height: 76,
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _onItemTapped(context, index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: t.home,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history_rounded),
              label: t.history,
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_circle_outline_rounded),
              selectedIcon: const Icon(Icons.add_circle_rounded),
              label: t.add,
            ),
            NavigationDestination(
              icon: const Icon(Icons.currency_exchange_outlined),
              selectedIcon: const Icon(Icons.currency_exchange_rounded),
              label: t.rates,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: t.settings,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellTexts {
  final String code;

  const _ShellTexts(this.code);

  String get home {
    switch (code) {
      case 'ur':
        return 'ہوم';
      case 'ar':
        return 'الرئيسية';
      case 'fa':
        return 'خانه';
      case 'de':
        return 'Start';
      case 'zh':
        return '首页';
      case 'fr':
        return 'Accueil';
      case 'es':
        return 'Inicio';
      case 'tr':
        return 'Ana Sayfa';
      case 'hi':
        return 'होम';
      case 'en':
      default:
        return 'Home';
    }
  }

  String get history {
    switch (code) {
      case 'ur':
        return 'ہسٹری';
      case 'ar':
        return 'السجل';
      case 'fa':
        return 'تاریخچه';
      case 'de':
        return 'Verlauf';
      case 'zh':
        return '记录';
      case 'fr':
        return 'Historique';
      case 'es':
        return 'Historial';
      case 'tr':
        return 'Geçmiş';
      case 'hi':
        return 'इतिहास';
      case 'en':
      default:
        return 'History';
    }
  }

  String get add {
    switch (code) {
      case 'ur':
        return 'شامل کریں';
      case 'ar':
        return 'إضافة';
      case 'fa':
        return 'افزودن';
      case 'de':
        return 'Hinzufügen';
      case 'zh':
        return '添加';
      case 'fr':
        return 'Ajouter';
      case 'es':
        return 'Añadir';
      case 'tr':
        return 'Ekle';
      case 'hi':
        return 'जोड़ें';
      case 'en':
      default:
        return 'Add';
    }
  }

  String get rates {
    switch (code) {
      case 'ur':
        return 'ریٹس';
      case 'ar':
        return 'الأسعار';
      case 'fa':
        return 'نرخ‌ها';
      case 'de':
        return 'Kurse';
      case 'zh':
        return '汇率';
      case 'fr':
        return 'Taux';
      case 'es':
        return 'Tasas';
      case 'tr':
        return 'Kurlar';
      case 'hi':
        return 'दरें';
      case 'en':
      default:
        return 'Rates';
    }
  }

  String get settings {
    switch (code) {
      case 'ur':
        return 'سیٹنگز';
      case 'ar':
        return 'الإعدادات';
      case 'fa':
        return 'تنظیمات';
      case 'de':
        return 'Einstellungen';
      case 'zh':
        return '设置';
      case 'fr':
        return 'Paramètres';
      case 'es':
        return 'Ajustes';
      case 'tr':
        return 'Ayarlar';
      case 'hi':
        return 'सेटिंग्स';
      case 'en':
      default:
        return 'Settings';
    }
  }
}