import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/recurring_bill_model.dart';
import '../data/recurring_bill_repository.dart';

final recurringBillRepositoryProvider = Provider<RecurringBillRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);

  return RecurringBillRepository(
    firestore: firestore,
    auth: auth,
  );
});

final recurringBillsProvider = StreamProvider<List<RecurringBillModel>>((ref) {
  final repository = ref.watch(recurringBillRepositoryProvider);

  return repository.watchRecurringBills();
});

final recurringBillsSummaryProvider = Provider<RecurringBillsSummary>((ref) {
  final billsAsync = ref.watch(recurringBillsProvider);

  return billsAsync.when(
    data: (bills) {
      final activeBills = bills.where((bill) => bill.isActive).toList();

      final upcomingBills = activeBills.where((bill) {
        return !bill.isPaidThisMonth && bill.daysUntilDue <= 7;
      }).length;

      final paidThisMonthBills = activeBills.where((bill) {
        return bill.isPaidThisMonth;
      }).length;

      final activeTotalsByCurrency = <String, double>{};

      for (final bill in activeBills) {
        final currency = bill.currency.trim().toUpperCase();

        activeTotalsByCurrency[currency] =
            (activeTotalsByCurrency[currency] ?? 0) + bill.amount;
      }

      return RecurringBillsSummary(
        totalBills: bills.length,
        activeBills: activeBills.length,
        inactiveBills: bills.length - activeBills.length,
        upcomingBills: upcomingBills,
        paidThisMonthBills: paidThisMonthBills,
        activeTotalsByCurrency: Map.unmodifiable(activeTotalsByCurrency),
        isLoading: false,
        hasError: false,
      );
    },
    loading: () => const RecurringBillsSummary(
      totalBills: 0,
      activeBills: 0,
      inactiveBills: 0,
      upcomingBills: 0,
      paidThisMonthBills: 0,
      activeTotalsByCurrency: <String, double>{},
      isLoading: true,
      hasError: false,
    ),
    error: (_, __) => const RecurringBillsSummary(
      totalBills: 0,
      activeBills: 0,
      inactiveBills: 0,
      upcomingBills: 0,
      paidThisMonthBills: 0,
      activeTotalsByCurrency: <String, double>{},
      isLoading: false,
      hasError: true,
    ),
  );
});

class RecurringBillsSummary {
  final int totalBills;
  final int activeBills;
  final int inactiveBills;
  final int upcomingBills;
  final int paidThisMonthBills;
  final Map<String, double> activeTotalsByCurrency;
  final bool isLoading;
  final bool hasError;

  const RecurringBillsSummary({
    required this.totalBills,
    required this.activeBills,
    required this.inactiveBills,
    required this.upcomingBills,
    required this.paidThisMonthBills,
    required this.activeTotalsByCurrency,
    required this.isLoading,
    required this.hasError,
  });
}