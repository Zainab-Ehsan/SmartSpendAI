import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../currency/providers/currency_providers.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/expense_model.dart';
import '../data/expense_repository.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);

  return ExpenseRepository(
    firestore: firestore,
    auth: auth,
  );
});

final recentExpensesProvider = StreamProvider<List<ExpenseModel>>((ref) {
  final repository = ref.watch(expenseRepositoryProvider);
  return repository.watchRecentExpenses();
});

final currentMonthExpensesProvider =
    StreamProvider<List<ExpenseModel>>((ref) {
  final repository = ref.watch(expenseRepositoryProvider);
  return repository.watchExpensesForMonth(DateTime.now());
});

final currentMonthSummaryProvider = Provider<MonthlyExpenseSummary>((ref) {
  final expensesAsync = ref.watch(currentMonthExpensesProvider);

  return expensesAsync.when(
    data: (expenses) {
      double income = 0;
      double expense = 0;

      for (final item in expenses) {
        if (item.type == ExpenseType.income) {
          income += item.convertedAmount;
        } else {
          expense += item.convertedAmount;
        }
      }

      return MonthlyExpenseSummary(
        income: income,
        expense: expense,
        balance: income - expense,
        currency: 'PKR',
      );
    },
    loading: () {
      return const MonthlyExpenseSummary(
        income: 0,
        expense: 0,
        balance: 0,
        currency: 'PKR',
        isLoading: true,
      );
    },
    error: (_, __) {
      return const MonthlyExpenseSummary(
        income: 0,
        expense: 0,
        balance: 0,
        currency: 'PKR',
        hasError: true,
      );
    },
  );
});

final displayMonthSummaryProvider =
    FutureProvider<MonthlyExpenseSummary>((ref) async {
  final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
  final summary = ref.watch(currentMonthSummaryProvider);

  if (summary.isLoading) {
    return MonthlyExpenseSummary(
      income: 0,
      expense: 0,
      balance: 0,
      currency: selectedCurrency,
      isLoading: true,
    );
  }

  if (summary.hasError) {
    return MonthlyExpenseSummary(
      income: 0,
      expense: 0,
      balance: 0,
      currency: selectedCurrency,
      hasError: true,
    );
  }

  if (selectedCurrency == 'PKR') {
    return MonthlyExpenseSummary(
      income: summary.income,
      expense: summary.expense,
      balance: summary.balance,
      currency: 'PKR',
    );
  }

  final currencyRepository = ref.watch(currencyRepositoryProvider);

  final exchangeRate = await currencyRepository.getExchangeRate(
    baseCurrency: 'PKR',
    targetCurrency: selectedCurrency,
    amount: 1,
  );

  final rate = exchangeRate.rate;

  return MonthlyExpenseSummary(
    income: summary.income * rate,
    expense: summary.expense * rate,
    balance: summary.balance * rate,
    currency: selectedCurrency,
  );
});

class MonthlyExpenseSummary {
  final double income;
  final double expense;
  final double balance;
  final String currency;
  final bool isLoading;
  final bool hasError;

  const MonthlyExpenseSummary({
    required this.income,
    required this.expense,
    required this.balance,
    required this.currency,
    this.isLoading = false,
    this.hasError = false,
  });
}