import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/budget_model.dart';
import '../data/budget_repository.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);

  return BudgetRepository(
    firestore: firestore,
    auth: auth,
  );
});

final currentMonthBudgetProvider = StreamProvider<BudgetModel?>((ref) {
  final repository = ref.watch(budgetRepositoryProvider);

  return repository.watchBudgetForMonth(DateTime.now());
});

final budgetStatusProvider = Provider<BudgetStatus>((ref) {
  final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
  final budgetAsync = ref.watch(currentMonthBudgetProvider);
  final summaryAsync = ref.watch(displayMonthSummaryProvider);

  return summaryAsync.when(
    data: (summary) {
      return budgetAsync.when(
        data: (budget) {
          final spent = summary.expense;
          final displayCurrency = summary.currency;

          if (budget == null || budget.monthlyLimit <= 0) {
            return BudgetStatus.empty(
              spent: spent,
              currency: displayCurrency,
            );
          }

          if (budget.currency != displayCurrency) {
            return BudgetStatus.empty(
              spent: spent,
              currency: displayCurrency,
            );
          }

          final limit = budget.monthlyLimit;
          final usedRatio = spent / limit;
          final remaining = limit - spent;

          return BudgetStatus(
            hasBudget: true,
            isLoading: false,
            hasError: false,
            limit: limit,
            spent: spent,
            remaining: remaining,
            usedRatio: usedRatio,
            alertThreshold: budget.alertThreshold,
            currency: displayCurrency,
          );
        },
        loading: () {
          return BudgetStatus.loading(
            currency: selectedCurrency,
          );
        },
        error: (_, __) {
          return BudgetStatus.error(
            currency: selectedCurrency,
          );
        },
      );
    },
    loading: () {
      return BudgetStatus.loading(
        currency: selectedCurrency,
      );
    },
    error: (_, __) {
      return BudgetStatus.error(
        currency: selectedCurrency,
      );
    },
  );
});

class BudgetStatus {
  final bool hasBudget;
  final bool isLoading;
  final bool hasError;
  final double limit;
  final double spent;
  final double remaining;
  final double usedRatio;
  final double alertThreshold;
  final String currency;

  const BudgetStatus({
    required this.hasBudget,
    required this.isLoading,
    required this.hasError,
    required this.limit,
    required this.spent,
    required this.remaining,
    required this.usedRatio,
    required this.alertThreshold,
    required this.currency,
  });

  factory BudgetStatus.empty({
    required double spent,
    String currency = 'PKR',
  }) {
    return BudgetStatus(
      hasBudget: false,
      isLoading: false,
      hasError: false,
      limit: 0,
      spent: spent,
      remaining: 0,
      usedRatio: 0,
      alertThreshold: 0.8,
      currency: currency,
    );
  }

  factory BudgetStatus.loading({
    String currency = 'PKR',
  }) {
    return BudgetStatus(
      hasBudget: false,
      isLoading: true,
      hasError: false,
      limit: 0,
      spent: 0,
      remaining: 0,
      usedRatio: 0,
      alertThreshold: 0.8,
      currency: currency,
    );
  }

  factory BudgetStatus.error({
    String currency = 'PKR',
  }) {
    return BudgetStatus(
      hasBudget: false,
      isLoading: false,
      hasError: true,
      limit: 0,
      spent: 0,
      remaining: 0,
      usedRatio: 0,
      alertThreshold: 0.8,
      currency: currency,
    );
  }

  bool get isNearLimit {
    return hasBudget && usedRatio >= alertThreshold && usedRatio < 1;
  }

  bool get isOverLimit {
    return hasBudget && usedRatio >= 1;
  }

  double get displayRatio {
    return usedRatio.clamp(0.0, 1.0);
  }
}