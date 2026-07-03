import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/app_language_provider.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

class SmartSpendApp extends ConsumerStatefulWidget {
  const SmartSpendApp({super.key});

  @override
  ConsumerState<SmartSpendApp> createState() => _SmartSpendAppState();
}

class _SmartSpendAppState extends ConsumerState<SmartSpendApp> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedLanguage();
    });
  }

  Future<void> _loadSavedLanguage() async {
    final languageCode =
        await ref.read(languageStorageProvider).loadLanguageCode();

    if (!mounted) return;

    ref.read(appLocaleProvider.notifier).state = Locale(languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(appLocaleProvider);

    return MaterialApp.router(
      title: 'SmartSpend AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (context, child) {
        if (child == null) {
          return const AppStartupErrorScreen();
        }

        return child;
      },
    );
  }
}

class AppStartupErrorScreen extends StatelessWidget {
  const AppStartupErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'App failed to load. Please check terminal errors.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}