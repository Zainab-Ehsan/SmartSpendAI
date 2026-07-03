import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/main_shell.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/providers/auth_providers.dart';

import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/budget/presentation/budget_screen.dart';
import '../../features/currency/presentation/currency_exchange_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';

import '../../features/expenses/data/expense_model.dart';
import '../../features/expenses/presentation/add_expense_screen.dart';
import '../../features/expenses/presentation/expense_history_screen.dart';

import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/settings_screen.dart';
import '../../features/receipt_scanner/presentation/receipt_scanner_screen.dart';
import '../../features/recurring/presentation/recurring_bills_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/savings/presentation/savings_goals_screen.dart';

import '/core/constants/app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.read(authRepositoryProvider);

  final refreshListenable = GoRouterRefreshStream(
    authRepository.authStateChanges(),
  );

  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final user = authRepository.currentUser;
      final location = state.matchedLocation;

      final isLoggedIn = user != null;

      final isAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.signup ||
          location == AppRoutes.forgotPassword;

      final isSignupVerificationPending = ref.read(
        signupVerificationPendingProvider,
      );

      if (!isLoggedIn && !isAuthRoute) {
        return AppRoutes.login;
      }

      if (isSignupVerificationPending && location == AppRoutes.signup) {
        return null;
      }

      if (isLoggedIn) {
        final isPasswordUser = user.providerData.any(
          (provider) => provider.providerId == 'password',
        );

        final isUnverifiedPasswordUser =
            isPasswordUser && !user.emailVerified;

        if (isUnverifiedPasswordUser) {
          if (location == AppRoutes.signup) {
            return null;
          }

          authRepository.logout();
          return AppRoutes.login;
        }

        if (isAuthRoute) {
          return AppRoutes.dashboard;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),

      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),

      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      ShellRoute(
        builder: (context, state, child) {
          return MainShell(
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) => const DashboardScreen(),
          ),

          GoRoute(
            path: AppRoutes.addExpense,
            builder: (context, state) => const AddExpenseScreen(),
          ),

          GoRoute(
            path: AppRoutes.editExpense,
            builder: (context, state) {
              final extra = state.extra;

              if (extra is ExpenseModel) {
                return AddExpenseScreen(
                  existingExpense: extra,
                );
              }

              return const InvalidEditExpenseScreen();
            },
          ),

          GoRoute(
            path: AppRoutes.expenseHistory,
            builder: (context, state) => const ExpenseHistoryScreen(),
          ),

          GoRoute(
            path: AppRoutes.currencyExchange,
            builder: (context, state) => const CurrencyExchangeScreen(),
          ),

          GoRoute(
            path: AppRoutes.analytics,
            builder: (context, state) => const AnalyticsScreen(),
          ),

          GoRoute(
            path: AppRoutes.budget,
            builder: (context, state) => const BudgetScreen(),
          ),

          GoRoute(
            path: AppRoutes.savingsGoals,
            builder: (context, state) => const SavingsGoalsScreen(),
          ),

          GoRoute(
            path: AppRoutes.recurringBills,
            builder: (context, state) => const RecurringBillsScreen(),
          ),

          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfileScreen(),
          ),

          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const SettingsScreen(),
          ),

          GoRoute(
            path: AppRoutes.receiptScanner,
            builder: (context, state) => const ReceiptScannerScreen(),
          ),

          GoRoute(
            path: AppRoutes.reports,
            builder: (context, state) => const ReportsScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen(
          (_) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class InvalidEditExpenseScreen extends StatelessWidget {
  const InvalidEditExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invalid Record'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 54,
                color: Color(0xFFEF4444),
              ),

              const SizedBox(height: 16),

              const Text(
                'Record not found',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Please go back to history and select a valid record to edit.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.expenseHistory),
                icon: const Icon(Icons.history_rounded),
                label: const Text('Go to History'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Page Not Found'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 54,
              ),

              const SizedBox(height: 16),

              const Text(
                'Page not found',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'The page you are looking for does not exist.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.dashboard),
                icon: const Icon(Icons.dashboard_rounded),
                label: const Text('Back to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}