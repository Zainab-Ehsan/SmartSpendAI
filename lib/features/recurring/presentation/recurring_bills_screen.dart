import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../budget/providers/budget_providers.dart';
import '../../currency/providers/currency_providers.dart';
import '../../expenses/data/expense_model.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../profile/data/user_settings_model.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/recurring_bill_model.dart';
import '../providers/recurring_bill_providers.dart';

class RecurringBillsScreen extends ConsumerWidget {
  const RecurringBillsScreen({super.key});

  static const String _storageBaseCurrency = 'PKR';

  static const List<String> _categories = [
    'Bills',
    'Rent',
    'Internet',
    'Subscriptions',
    'Loan',
    'Insurance',
    'Education',
    'Health',
    'Transport',
    'Other',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(recurringBillsProvider);
    final summary = ref.watch(recurringBillsSummaryProvider);
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _RecurringTexts(languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.recurringBills),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showBillForm(
            context: context,
            ref: ref,
            selectedCurrency: selectedCurrency,
            t: t,
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(t.newBill),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _invalidateFinanceProviders(ref);

            await Future.delayed(
              const Duration(milliseconds: 300),
            );
          },
          child: billsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, _) {
              return _RecurringBillsErrorState(
                message: error.toString(),
                t: t,
              );
            },
            data: (bills) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 820,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _RecurringBillsHeaderCard(
                            summary: summary,
                            t: t,
                          ),
                          const SizedBox(height: 16),
                          if (bills.isEmpty)
                            _EmptyRecurringBillsCard(
                              t: t,
                              onCreateBill: () {
                                _showBillForm(
                                  context: context,
                                  ref: ref,
                                  selectedCurrency: selectedCurrency,
                                  t: t,
                                );
                              },
                            )
                          else
                            ...List.generate(
                              bills.length,
                              (index) {
                                final bill = bills[index];

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: index == bills.length - 1 ? 86 : 12,
                                  ),
                                  child: _RecurringBillCard(
                                    bill: bill,
                                    t: t,
                                    onMarkPaid: () {
                                      _markBillAsPaid(
                                        context: context,
                                        ref: ref,
                                        bill: bill,
                                        t: t,
                                      );
                                    },
                                    onUndoPaid: () {
                                      _undoPaidThisMonth(
                                        context: context,
                                        ref: ref,
                                        bill: bill,
                                        t: t,
                                      );
                                    },
                                    onToggle: (value) {
                                      _toggleBillStatus(
                                        context: context,
                                        ref: ref,
                                        bill: bill,
                                        value: value,
                                      );
                                    },
                                    onEdit: () {
                                      _showBillForm(
                                        context: context,
                                        ref: ref,
                                        selectedCurrency: selectedCurrency,
                                        existingBill: bill,
                                        t: t,
                                      );
                                    },
                                    onDelete: () {
                                      _deleteBill(
                                        context: context,
                                        ref: ref,
                                        bill: bill,
                                        t: t,
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _markBillAsPaid({
    required BuildContext context,
    required WidgetRef ref,
    required RecurringBillModel bill,
    required _RecurringTexts t,
  }) async {
    if (!bill.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.inactiveCannotBePaid),
        ),
      );
      return;
    }

    if (bill.isPaidThisMonth) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.alreadyPaidThisMonth),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.payments_rounded,
            color: Color(0xFF16A34A),
            size: 42,
          ),
          title: Text(t.markAsPaidQuestion),
          content: Text(
            t.markAsPaidMessage(bill.title),
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.check_rounded),
              label: Text(t.markPaid),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _runWithLoading<void>(
        context: context,
        message: t.markingBillPaid,
        task: () async {
          final cleanCurrency = bill.currency.trim().toUpperCase();

          double exchangeRate = 1;
          double convertedAmount = bill.amount;

          if (cleanCurrency != _storageBaseCurrency) {
            final exchangeRateResult = await ref
                .read(currencyRepositoryProvider)
                .getExchangeRate(
                  baseCurrency: cleanCurrency,
                  targetCurrency: _storageBaseCurrency,
                  amount: 1,
                );

            exchangeRate = exchangeRateResult.rate;
            convertedAmount = bill.amount * exchangeRate;
          }

          final expense = ExpenseModel(
            id: '',
            title: bill.title,
            amount: bill.amount,
            currency: cleanCurrency,
            baseCurrency: _storageBaseCurrency,
            convertedAmount: convertedAmount,
            exchangeRate: exchangeRate,
            category: bill.category,
            type: ExpenseType.expense,
            date: DateTime.now(),
            note: _buildPaidBillNote(
              bill: bill,
              t: t,
            ),
            createdAt: null,
            updatedAt: null,
          );

          await ref
              .read(recurringBillRepositoryProvider)
              .markBillPaidForCurrentMonth(
                billId: bill.id,
                expense: expense,
              );
        },
      );

      _invalidateFinanceProviders(ref);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.billMarkedPaid(bill.title)),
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

  Future<void> _undoPaidThisMonth({
    required BuildContext context,
    required WidgetRef ref,
    required RecurringBillModel bill,
    required _RecurringTexts t,
  }) async {
    if (!bill.isPaidThisMonth) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.notPaidThisMonth),
        ),
      );
      return;
    }

    final hasLinkedExpense =
        bill.lastPaidExpenseId != null && bill.lastPaidExpenseId!.isNotEmpty;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.undo_rounded,
            color: Color(0xFFF59E0B),
            size: 42,
          ),
          title: Text(t.undoPaymentQuestion),
          content: Text(
            hasLinkedExpense
                ? t.undoPaymentWithExpense(bill.title)
                : t.undoPaymentWithoutExpense(bill.title),
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.undo_rounded),
              label: Text(t.undo),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _runWithLoading<void>(
        context: context,
        message: t.undoingPayment,
        task: () {
          return ref
              .read(recurringBillRepositoryProvider)
              .undoPaidForCurrentMonth(
                billId: bill.id,
              );
        },
      );

      _invalidateFinanceProviders(ref);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.paymentUndone(bill.title)),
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

  String _buildPaidBillNote({
    required RecurringBillModel bill,
    required _RecurringTexts t,
  }) {
    final billNote = bill.note.trim();
    final monthKey = RecurringBillModel.currentMonthKey();

    if (billNote.isEmpty) {
      return t.paidFromRecurringBill(monthKey);
    }

    return '${t.paidFromRecurringBill(monthKey)}\n${t.billNote}: $billNote';
  }

  Future<void> _showBillForm({
    required BuildContext context,
    required WidgetRef ref,
    required String selectedCurrency,
    required _RecurringTexts t,
    RecurringBillModel? existingBill,
  }) async {
    final result = await showDialog<_RecurringBillFormData>(
      context: context,
      builder: (context) {
        return _RecurringBillFormDialog(
          selectedCurrency: selectedCurrency,
          categories: _categories,
          existingBill: existingBill,
          t: t,
        );
      },
    );

    if (result == null) return;

    try {
      final repository = ref.read(recurringBillRepositoryProvider);

      if (existingBill == null) {
        await repository.addBill(
          RecurringBillModel(
            id: '',
            title: result.title,
            amount: result.amount,
            currency: result.currency,
            category: result.category,
            dueDay: result.dueDay,
            isActive: result.isActive,
            note: result.note,
            createdAt: null,
            updatedAt: null,
          ),
        );
      } else {
        await repository.updateBill(
          existingBill.copyWith(
            title: result.title,
            amount: result.amount,
            currency: result.currency,
            category: result.category,
            dueDay: result.dueDay,
            isActive: result.isActive,
            note: result.note,
          ),
        );
      }

      ref.invalidate(recurringBillsProvider);
      ref.invalidate(recurringBillsSummaryProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingBill == null ? t.billCreated : t.billUpdated,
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

  Future<void> _toggleBillStatus({
    required BuildContext context,
    required WidgetRef ref,
    required RecurringBillModel bill,
    required bool value,
  }) async {
    try {
      await ref.read(recurringBillRepositoryProvider).toggleBillStatus(
            billId: bill.id,
            isActive: value,
          );

      ref.invalidate(recurringBillsProvider);
      ref.invalidate(recurringBillsSummaryProvider);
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

  Future<void> _deleteBill({
    required BuildContext context,
    required WidgetRef ref,
    required RecurringBillModel bill,
    required _RecurringTexts t,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFEF4444),
            size: 42,
          ),
          title: Text(t.deleteBillQuestion),
          content: Text(
            t.deleteBillMessage(bill.title),
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.delete),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ref.read(recurringBillRepositoryProvider).deleteBill(bill.id);

      ref.invalidate(recurringBillsProvider);
      ref.invalidate(recurringBillsSummaryProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.billDeleted),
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
    ref.invalidate(recurringBillsProvider);
    ref.invalidate(recurringBillsSummaryProvider);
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
}

class _RecurringBillsHeaderCard extends StatelessWidget {
  final RecurringBillsSummary summary;
  final _RecurringTexts t;

  const _RecurringBillsHeaderCard({
    required this.summary,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            top: -38,
            end: -30,
            child: Container(
              height: 118,
              width: 118,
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
              height: 96,
              width: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 62,
                    width: 62,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.event_repeat_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      t.recurringBills,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                t.activeBillsCount(summary.activeBills),
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderChip(
                    text: t.totalCount(summary.totalBills),
                    icon: Icons.receipt_long_rounded,
                  ),
                  _HeaderChip(
                    text: t.dueSoonCount(summary.upcomingBills),
                    icon: Icons.schedule_rounded,
                  ),
                  _HeaderChip(
                    text: t.paidCount(summary.paidThisMonthBills),
                    icon: Icons.check_circle_rounded,
                  ),
                  _HeaderChip(
                    text: t.inactiveCount(summary.inactiveBills),
                    icon: Icons.pause_circle_outline_rounded,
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

class _RecurringBillCard extends StatelessWidget {
  final RecurringBillModel bill;
  final VoidCallback onMarkPaid;
  final VoidCallback onUndoPaid;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final _RecurringTexts t;

  const _RecurringBillCard({
    required this.bill,
    required this.onMarkPaid,
    required this.onUndoPaid,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final isDueSoon = bill.isDueSoon;
    final isDueToday = bill.isDueToday;
    final isPaidThisMonth = bill.isPaidThisMonth;

    Color statusColor = const Color(0xFF16A34A);
    IconData statusIcon = Icons.check_circle_rounded;
    String statusText = t.dueInDays(bill.daysUntilDue);

    if (!bill.isActive) {
      statusColor = const Color(0xFF64748B);
      statusIcon = Icons.pause_circle_outline_rounded;
      statusText = t.inactive;
    } else if (isPaidThisMonth) {
      statusColor = const Color(0xFF16A34A);
      statusIcon = Icons.verified_rounded;
      statusText = t.paidThisMonth;
    } else if (isDueToday) {
      statusColor = const Color(0xFFEF4444);
      statusIcon = Icons.warning_rounded;
      statusText = t.dueToday;
    } else if (isDueSoon) {
      statusColor = const Color(0xFFF59E0B);
      statusIcon = Icons.schedule_rounded;
      statusText = t.dueSoon;
    }

    final canMarkPaid = bill.isActive && !isPaidThisMonth;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: statusColor.withOpacity(0.12),
                child: Icon(
                  statusIcon,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      t.categoryDueDay(
                        category: t.categoryName(bill.category),
                        day: bill.dueDay,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: bill.isActive,
                onChanged: onToggle,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BillInfoBox(
                  title: t.amount,
                  value: CurrencyFormatter.format(
                    bill.amount,
                    symbol: bill.currency,
                  ),
                  color: const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BillInfoBox(
                  title: t.status,
                  value: statusText,
                  color: statusColor,
                ),
              ),
            ],
          ),
          if (bill.note.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withOpacity(0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                bill.note,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (isPaidThisMonth)
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: onUndoPaid,
                icon: const Icon(Icons.undo_rounded),
                label: Text(t.undoPayment),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: canMarkPaid ? onMarkPaid : null,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(t.markAsPaid),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(t.edit),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(t.delete),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillInfoBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _BillInfoBox({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withOpacity(0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringBillFormDialog extends StatefulWidget {
  final String selectedCurrency;
  final List<String> categories;
  final RecurringBillModel? existingBill;
  final _RecurringTexts t;

  const _RecurringBillFormDialog({
    required this.selectedCurrency,
    required this.categories,
    required this.existingBill,
    required this.t,
  });

  @override
  State<_RecurringBillFormDialog> createState() =>
      _RecurringBillFormDialogState();
}

class _RecurringBillFormDialogState extends State<_RecurringBillFormDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _currency;
  late String _category;
  late int _dueDay;
  late bool _isActive;

  @override
  void initState() {
    super.initState();

    final existingBill = widget.existingBill;

    _titleController = TextEditingController(
      text: existingBill?.title ?? '',
    );

    _amountController = TextEditingController(
      text: existingBill == null ? '' : existingBill.amount.toStringAsFixed(0),
    );

    _noteController = TextEditingController(
      text: existingBill?.note ?? '',
    );

    _currency = existingBill?.currency ?? widget.selectedCurrency;

    final existingCategory = existingBill?.category ?? 'Bills';
    _category = widget.categories.contains(existingCategory)
        ? existingCategory
        : 'Bills';

    final existingDueDay = existingBill?.dueDay ?? 1;
    _dueDay = existingDueDay.clamp(1, 28);

    _isActive = existingBill?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    final note = _noteController.text.trim();

    if (title.isEmpty) {
      _showMessage(widget.t.enterBillTitle);
      return;
    }

    if (amount <= 0) {
      _showMessage(widget.t.amountGreaterThanZero);
      return;
    }

    Navigator.pop(
      context,
      _RecurringBillFormData(
        title: title,
        amount: amount,
        currency: _currency,
        category: _category,
        dueDay: _dueDay,
        isActive: _isActive,
        note: note,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingBill != null;

    return AlertDialog(
      title: Text(
        isEditing ? widget.t.editRecurringBill : widget.t.newRecurringBill,
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 520,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: widget.t.billTitle,
                  hintText: widget.t.billTitleHint,
                  prefixIcon: const Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[0-9.]'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: widget.t.amount,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _currency,
                decoration: InputDecoration(
                  labelText: widget.t.currency,
                  prefixIcon: const Icon(Icons.currency_exchange_rounded),
                ),
                items: UserSettingsModel.supportedBaseCurrencies.map(
                  (currency) {
                    return DropdownMenuItem(
                      value: currency,
                      child: Text(currency),
                    );
                  },
                ).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _currency = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: InputDecoration(
                  labelText: widget.t.category,
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: widget.categories.map(
                  (category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(widget.t.categoryName(category)),
                    );
                  },
                ).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _category = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _dueDay,
                decoration: InputDecoration(
                  labelText: widget.t.dueDay,
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
                ),
                items: List.generate(28, (index) => index + 1).map(
                  (day) {
                    return DropdownMenuItem(
                      value: day,
                      child: Text(widget.t.dayOfEveryMonth(day)),
                    );
                  },
                ).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _dueDay = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.t.activeBill,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: Text(widget.t.activeBillSubtitle),
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: widget.t.noteOptional,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.t.cancel),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: Icon(isEditing ? Icons.save_outlined : Icons.add_rounded),
          label: Text(isEditing ? widget.t.save : widget.t.create),
        ),
      ],
    );
  }
}

class _RecurringBillFormData {
  final String title;
  final double amount;
  final String currency;
  final String category;
  final int dueDay;
  final bool isActive;
  final String note;

  const _RecurringBillFormData({
    required this.title,
    required this.amount,
    required this.currency,
    required this.category,
    required this.dueDay,
    required this.isActive,
    required this.note,
  });
}

class _EmptyRecurringBillsCard extends StatelessWidget {
  final VoidCallback onCreateBill;
  final _RecurringTexts t;

  const _EmptyRecurringBillsCard({
    required this.onCreateBill,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(
            Icons.event_repeat_rounded,
            size: 56,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            t.noRecurringBillsYet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.emptyBillsMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreateBill,
            icon: const Icon(Icons.add_rounded),
            label: Text(t.createBill),
          ),
        ],
      ),
    );
  }
}

class _RecurringBillsErrorState extends StatelessWidget {
  final String message;
  final _RecurringTexts t;

  const _RecurringBillsErrorState({
    required this.message,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 820,
            ),
            child: AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.recurringBillsFailed,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message.replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
            size: 14,
          ),
          const SizedBox(width: 5),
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

class _RecurringTexts {
  final String code;

  const _RecurringTexts(this.code);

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

  String get newBill => _v(
        en: 'New Bill',
        ur: 'نیا Bill',
        ar: 'فاتورة جديدة',
        fa: 'قبض جدید',
        de: 'Neue Rechnung',
        zh: '新账单',
        fr: 'Nouvelle facture',
        es: 'Nueva factura',
        tr: 'Yeni Fatura',
        hi: 'नया Bill',
      );

  String activeBillsCount(int count) => _v(
        en: '$count Active Bills',
        ur: '$count Active Bills',
        ar: '$count فواتير نشطة',
        fa: '$count قبض فعال',
        de: '$count aktive Rechnungen',
        zh: '$count 个活跃账单',
        fr: '$count factures actives',
        es: '$count facturas activas',
        tr: '$count aktif fatura',
        hi: '$count Active Bills',
      );

  String totalCount(int count) => _v(
        en: '$count Total',
        ur: '$count Total',
        ar: '$count الإجمالي',
        fa: '$count کل',
        de: '$count gesamt',
        zh: '$count 总计',
        fr: '$count total',
        es: '$count total',
        tr: '$count toplam',
        hi: '$count Total',
      );

  String dueSoonCount(int count) => _v(
        en: '$count Due Soon',
        ur: '$count Due Soon',
        ar: '$count مستحقة قريباً',
        fa: '$count نزدیک سررسید',
        de: '$count bald fällig',
        zh: '$count 个即将到期',
        fr: '$count bientôt dues',
        es: '$count vencen pronto',
        tr: '$count yakında',
        hi: '$count Due Soon',
      );

  String paidCount(int count) => _v(
        en: '$count Paid',
        ur: '$count Paid',
        ar: '$count مدفوعة',
        fa: '$count پرداخت‌شده',
        de: '$count bezahlt',
        zh: '$count 已支付',
        fr: '$count payées',
        es: '$count pagadas',
        tr: '$count ödendi',
        hi: '$count Paid',
      );

  String inactiveCount(int count) => _v(
        en: '$count Inactive',
        ur: '$count Inactive',
        ar: '$count غير نشطة',
        fa: '$count غیرفعال',
        de: '$count inaktiv',
        zh: '$count 个停用',
        fr: '$count inactives',
        es: '$count inactivas',
        tr: '$count pasif',
        hi: '$count Inactive',
      );

  String get inactiveCannotBePaid => _v(
        en: 'Inactive bills cannot be marked as paid.',
        ur: 'Inactive bills paid mark نہیں ہو سکتے۔',
        ar: 'لا يمكن وضع الفواتير غير النشطة كمدفوعة.',
        fa: 'قبض‌های غیرفعال را نمی‌توان پرداخت‌شده کرد.',
        de: 'Inaktive Rechnungen können nicht als bezahlt markiert werden.',
        zh: '停用账单不能标记为已支付。',
        fr: 'Les factures inactives ne peuvent pas être marquées comme payées.',
        es: 'Las facturas inactivas no se pueden marcar como pagadas.',
        tr: 'Pasif faturalar ödendi olarak işaretlenemez.',
        hi: 'Inactive bills को paid mark नहीं कर सकते।',
      );

  String get alreadyPaidThisMonth => _v(
        en: 'This bill is already paid for this month.',
        ur: 'یہ bill اس ماہ پہلے ہی paid ہے۔',
        ar: 'هذه الفاتورة مدفوعة بالفعل لهذا الشهر.',
        fa: 'این قبض برای این ماه قبلاً پرداخت شده است.',
        de: 'Diese Rechnung ist für diesen Monat bereits bezahlt.',
        zh: '此账单本月已支付。',
        fr: 'Cette facture est déjà payée ce mois-ci.',
        es: 'Esta factura ya está pagada este mes.',
        tr: 'Bu fatura bu ay zaten ödendi.',
        hi: 'यह bill इस महीने already paid है।',
      );

  String get markAsPaidQuestion => _v(
        en: 'Mark as Paid?',
        ur: 'Paid mark کریں؟',
        ar: 'وضع كمدفوعة؟',
        fa: 'به‌عنوان پرداخت‌شده علامت بزنید؟',
        de: 'Als bezahlt markieren?',
        zh: '标记为已支付？',
        fr: 'Marquer comme payée ?',
        es: '¿Marcar como pagada?',
        tr: 'Ödendi olarak işaretlensin mi?',
        hi: 'Paid mark करें?',
      );

  String markAsPaidMessage(String title) => _v(
        en:
            'This will create an expense record for "$title" and lock this bill as paid for the current month.',
        ur:
            'یہ "$title" کے لیے expense record create کرے گا اور اس bill کو current month کے لیے paid lock کرے گا۔',
        ar:
            'سيؤدي هذا إلى إنشاء سجل مصروف لـ "$title" وتثبيت الفاتورة كمدفوعة للشهر الحالي.',
        fa:
            'این برای "$title" رکورد هزینه می‌سازد و قبض را برای ماه جاری پرداخت‌شده می‌کند.',
        de:
            'Dies erstellt einen Ausgabeneintrag für "$title" und markiert die Rechnung für diesen Monat als bezahlt.',
        zh: '这将为“$title”创建一条支出记录，并将此账单锁定为本月已支付。',
        fr:
            'Cela créera une dépense pour "$title" et marquera cette facture comme payée pour le mois.',
        es:
            'Esto creará un gasto para "$title" y marcará esta factura como pagada este mes.',
        tr:
            '"$title" için gider kaydı oluşturur ve bu faturayı bu ay için ödendi yapar.',
        hi:
            'यह "$title" के लिए expense record create करेगा और current month के लिए paid lock करेगा।',
      );

  String get markPaid => _v(
        en: 'Mark Paid',
        ur: 'Paid Mark کریں',
        ar: 'تحديد كمدفوعة',
        fa: 'پرداخت‌شده',
        de: 'Bezahlt markieren',
        zh: '标记已支付',
        fr: 'Marquer payée',
        es: 'Marcar pagada',
        tr: 'Ödendi İşaretle',
        hi: 'Paid Mark करें',
      );

  String get markingBillPaid => _v(
        en: 'Marking bill as paid...',
        ur: 'Bill کو paid mark کیا جا رہا ہے...',
        ar: 'جارٍ وضع الفاتورة كمدفوعة...',
        fa: 'در حال علامت‌زدن قبض...',
        de: 'Rechnung wird als bezahlt markiert...',
        zh: '正在标记账单为已支付...',
        fr: 'Marquage de la facture...',
        es: 'Marcando factura...',
        tr: 'Fatura ödendi işaretleniyor...',
        hi: 'Bill को paid mark किया जा रहा है...',
      );

  String billMarkedPaid(String title) => _v(
        en: '$title marked as paid for this month.',
        ur: '$title اس ماہ کے لیے paid mark ہو گیا۔',
        ar: 'تم وضع $title كمدفوعة لهذا الشهر.',
        fa: '$title برای این ماه پرداخت‌شده شد.',
        de: '$title wurde für diesen Monat als bezahlt markiert.',
        zh: '$title 已标记为本月已支付。',
        fr: '$title marquée comme payée ce mois-ci.',
        es: '$title marcada como pagada este mes.',
        tr: '$title bu ay için ödendi işaretlendi.',
        hi: '$title इस महीने के लिए paid mark हो गया।',
      );

  String get notPaidThisMonth => _v(
        en: 'This bill is not paid for this month.',
        ur: 'یہ bill اس ماہ paid نہیں ہے۔',
        ar: 'هذه الفاتورة غير مدفوعة لهذا الشهر.',
        fa: 'این قبض برای این ماه پرداخت نشده است.',
        de: 'Diese Rechnung ist für diesen Monat nicht bezahlt.',
        zh: '此账单本月未支付。',
        fr: 'Cette facture n’est pas payée ce mois-ci.',
        es: 'Esta factura no está pagada este mes.',
        tr: 'Bu fatura bu ay ödenmedi.',
        hi: 'यह bill इस महीने paid नहीं है।',
      );

  String get undoPaymentQuestion => _v(
        en: 'Undo Payment?',
        ur: 'Payment undo کریں؟',
        ar: 'التراجع عن الدفع؟',
        fa: 'لغو پرداخت؟',
        de: 'Zahlung rückgängig machen?',
        zh: '撤销支付？',
        fr: 'Annuler le paiement ?',
        es: '¿Deshacer pago?',
        tr: 'Ödeme geri alınsın mı?',
        hi: 'Payment undo करें?',
      );

  String undoPaymentWithExpense(String title) => _v(
        en:
            'This will remove the paid status from "$title" and delete the expense record created from this bill.',
        ur:
            'یہ "$title" سے paid status remove کرے گا اور اس bill سے created expense record delete کرے گا۔',
        ar:
            'سيزيل هذا حالة الدفع من "$title" ويحذف سجل المصروف المنشأ من هذه الفاتورة.',
        fa:
            'این وضعیت پرداخت "$title" را حذف کرده و رکورد هزینه ساخته‌شده را حذف می‌کند.',
        de:
            'Dies entfernt den Zahlungsstatus von "$title" und löscht den erzeugten Ausgabeneintrag.',
        zh: '这将移除“$title”的已支付状态，并删除由此账单创建的支出记录。',
        fr:
            'Cela retirera le statut payé de "$title" et supprimera la dépense créée.',
        es:
            'Esto quitará el estado pagado de "$title" y eliminará el gasto creado.',
        tr:
            '"$title" ödeme durumunu kaldırır ve oluşturulan gider kaydını siler.',
        hi:
            'यह "$title" से paid status remove करेगा और created expense record delete करेगा।',
      );

  String undoPaymentWithoutExpense(String title) => _v(
        en:
            'This will remove the paid status from "$title". No linked expense record was found, so only the paid status will be cleared.',
        ur:
            'یہ "$title" سے paid status remove کرے گا۔ Linked expense record نہیں ملا، اس لیے صرف paid status clear ہو گا۔',
        ar:
            'سيزيل هذا حالة الدفع من "$title". لم يتم العثور على سجل مصروف مرتبط، لذلك سيتم مسح الحالة فقط.',
        fa:
            'این وضعیت پرداخت "$title" را حذف می‌کند. رکورد هزینه مرتبط یافت نشد.',
        de:
            'Dies entfernt den Zahlungsstatus von "$title". Kein verknüpfter Ausgabeneintrag gefunden.',
        zh: '这将移除“$title”的已支付状态。未找到关联支出记录。',
        fr:
            'Cela retirera le statut payé de "$title". Aucune dépense liée trouvée.',
        es:
            'Esto quitará el estado pagado de "$title". No se encontró gasto vinculado.',
        tr:
            '"$title" ödeme durumu kaldırılır. Bağlı gider kaydı bulunamadı.',
        hi:
            'यह "$title" से paid status remove करेगा। Linked expense record नहीं मिला।',
      );

  String get undo => _v(
        en: 'Undo',
        ur: 'Undo',
        ar: 'تراجع',
        fa: 'لغو',
        de: 'Rückgängig',
        zh: '撤销',
        fr: 'Annuler',
        es: 'Deshacer',
        tr: 'Geri Al',
        hi: 'Undo',
      );

  String get undoingPayment => _v(
        en: 'Undoing payment...',
        ur: 'Payment undo ہو رہی ہے...',
        ar: 'جارٍ التراجع عن الدفع...',
        fa: 'در حال لغو پرداخت...',
        de: 'Zahlung wird rückgängig gemacht...',
        zh: '正在撤销支付...',
        fr: 'Annulation du paiement...',
        es: 'Deshaciendo pago...',
        tr: 'Ödeme geri alınıyor...',
        hi: 'Payment undo हो रही है...',
      );

  String paymentUndone(String title) => _v(
        en: '$title payment undone for this month.',
        ur: '$title کی payment اس ماہ کے لیے undo ہو گئی۔',
        ar: 'تم التراجع عن دفع $title لهذا الشهر.',
        fa: 'پرداخت $title برای این ماه لغو شد.',
        de: 'Zahlung für $title wurde für diesen Monat rückgängig gemacht.',
        zh: '$title 本月支付已撤销。',
        fr: 'Paiement de $title annulé pour ce mois.',
        es: 'Pago de $title deshecho este mes.',
        tr: '$title ödemesi bu ay için geri alındı.',
        hi: '$title payment इस महीने के लिए undo हो गई।',
      );

  String get inactive => _v(
        en: 'Inactive',
        ur: 'Inactive',
        ar: 'غير نشط',
        fa: 'غیرفعال',
        de: 'Inaktiv',
        zh: '停用',
        fr: 'Inactif',
        es: 'Inactivo',
        tr: 'Pasif',
        hi: 'Inactive',
      );

  String get paidThisMonth => _v(
        en: 'Paid this month',
        ur: 'اس ماہ paid',
        ar: 'مدفوعة هذا الشهر',
        fa: 'پرداخت‌شده این ماه',
        de: 'Diesen Monat bezahlt',
        zh: '本月已支付',
        fr: 'Payée ce mois-ci',
        es: 'Pagada este mes',
        tr: 'Bu ay ödendi',
        hi: 'इस महीने paid',
      );

  String get dueToday => _v(
        en: 'Due today',
        ur: 'آج due',
        ar: 'مستحقة اليوم',
        fa: 'سررسید امروز',
        de: 'Heute fällig',
        zh: '今天到期',
        fr: 'Due aujourd’hui',
        es: 'Vence hoy',
        tr: 'Bugün son gün',
        hi: 'आज due',
      );

  String get dueSoon => _v(
        en: 'Due soon',
        ur: 'Due soon',
        ar: 'مستحقة قريباً',
        fa: 'نزدیک سررسید',
        de: 'Bald fällig',
        zh: '即将到期',
        fr: 'Bientôt due',
        es: 'Vence pronto',
        tr: 'Yakında',
        hi: 'Due soon',
      );

  String dueInDays(int days) => _v(
        en: 'Due in $days days',
        ur: '$days دن میں due',
        ar: 'مستحقة خلال $days أيام',
        fa: 'سررسید در $days روز',
        de: 'Fällig in $days Tagen',
        zh: '$days 天后到期',
        fr: 'Due dans $days jours',
        es: 'Vence en $days días',
        tr: '$days gün içinde',
        hi: '$days दिनों में due',
      );

  String categoryDueDay({
    required String category,
    required int day,
  }) =>
      _v(
        en: '$category • Every month on day $day',
        ur: '$category • ہر ماہ day $day',
        ar: '$category • كل شهر في اليوم $day',
        fa: '$category • هر ماه در روز $day',
        de: '$category • Jeden Monat am Tag $day',
        zh: '$category • 每月第 $day 天',
        fr: '$category • Chaque mois le jour $day',
        es: '$category • Cada mes el día $day',
        tr: '$category • Her ay $day. gün',
        hi: '$category • हर महीने day $day',
      );

  String get amount => _v(
        en: 'Amount',
        ur: 'Amount',
        ar: 'المبلغ',
        fa: 'مبلغ',
        de: 'Betrag',
        zh: '金额',
        fr: 'Montant',
        es: 'Importe',
        tr: 'Tutar',
        hi: 'Amount',
      );

  String get status => _v(
        en: 'Status',
        ur: 'Status',
        ar: 'الحالة',
        fa: 'وضعیت',
        de: 'Status',
        zh: '状态',
        fr: 'Statut',
        es: 'Estado',
        tr: 'Durum',
        hi: 'Status',
      );

  String get undoPayment => _v(
        en: 'Undo Payment',
        ur: 'Payment Undo کریں',
        ar: 'التراجع عن الدفع',
        fa: 'لغو پرداخت',
        de: 'Zahlung rückgängig machen',
        zh: '撤销支付',
        fr: 'Annuler le paiement',
        es: 'Deshacer pago',
        tr: 'Ödemeyi Geri Al',
        hi: 'Payment Undo करें',
      );

  String get markAsPaid => _v(
        en: 'Mark as Paid',
        ur: 'Paid Mark کریں',
        ar: 'وضع كمدفوعة',
        fa: 'علامت پرداخت‌شده',
        de: 'Als bezahlt markieren',
        zh: '标记为已支付',
        fr: 'Marquer comme payée',
        es: 'Marcar como pagada',
        tr: 'Ödendi İşaretle',
        hi: 'Paid Mark करें',
      );

  String get edit => _v(
        en: 'Edit',
        ur: 'Edit',
        ar: 'تعديل',
        fa: 'ویرایش',
        de: 'Bearbeiten',
        zh: '编辑',
        fr: 'Modifier',
        es: 'Editar',
        tr: 'Düzenle',
        hi: 'Edit',
      );

  String get delete => _v(
        en: 'Delete',
        ur: 'Delete',
        ar: 'حذف',
        fa: 'حذف',
        de: 'Löschen',
        zh: '删除',
        fr: 'Supprimer',
        es: 'Eliminar',
        tr: 'Sil',
        hi: 'Delete',
      );

  String get editRecurringBill => _v(
        en: 'Edit Recurring Bill',
        ur: 'Recurring Bill Edit کریں',
        ar: 'تعديل الفاتورة المتكررة',
        fa: 'ویرایش قبض تکراری',
        de: 'Wiederkehrende Rechnung bearbeiten',
        zh: '编辑周期账单',
        fr: 'Modifier la facture récurrente',
        es: 'Editar factura recurrente',
        tr: 'Tekrarlayan Faturayı Düzenle',
        hi: 'Recurring Bill Edit करें',
      );

  String get newRecurringBill => _v(
        en: 'New Recurring Bill',
        ur: 'نیا Recurring Bill',
        ar: 'فاتورة متكررة جديدة',
        fa: 'قبض تکراری جدید',
        de: 'Neue wiederkehrende Rechnung',
        zh: '新周期账单',
        fr: 'Nouvelle facture récurrente',
        es: 'Nueva factura recurrente',
        tr: 'Yeni Tekrarlayan Fatura',
        hi: 'नया Recurring Bill',
      );

  String get billTitle => _v(
        en: 'Bill Title',
        ur: 'Bill Title',
        ar: 'عنوان الفاتورة',
        fa: 'عنوان قبض',
        de: 'Rechnungstitel',
        zh: '账单标题',
        fr: 'Titre de la facture',
        es: 'Título de factura',
        tr: 'Fatura Başlığı',
        hi: 'Bill Title',
      );

  String get billTitleHint => _v(
        en: 'Example: Internet, Rent, Netflix',
        ur: 'مثلاً Internet, Rent, Netflix',
        ar: 'مثال: الإنترنت، الإيجار، Netflix',
        fa: 'مثلاً اینترنت، اجاره، نتفلیکس',
        de: 'Beispiel: Internet, Miete, Netflix',
        zh: '例如：网络、租金、Netflix',
        fr: 'Exemple : Internet, loyer, Netflix',
        es: 'Ejemplo: Internet, renta, Netflix',
        tr: 'Örnek: İnternet, Kira, Netflix',
        hi: 'Example: Internet, Rent, Netflix',
      );

  String get currency => _v(
        en: 'Currency',
        ur: 'کرنسی',
        ar: 'العملة',
        fa: 'ارز',
        de: 'Währung',
        zh: '货币',
        fr: 'Devise',
        es: 'Moneda',
        tr: 'Para Birimi',
        hi: 'Currency',
      );

  String get category => _v(
        en: 'Category',
        ur: 'Category',
        ar: 'الفئة',
        fa: 'دسته',
        de: 'Kategorie',
        zh: '类别',
        fr: 'Catégorie',
        es: 'Categoría',
        tr: 'Kategori',
        hi: 'Category',
      );

  String get dueDay => _v(
        en: 'Due Day',
        ur: 'Due Day',
        ar: 'يوم الاستحقاق',
        fa: 'روز سررسید',
        de: 'Fälligkeitstag',
        zh: '到期日',
        fr: 'Jour d’échéance',
        es: 'Día de vencimiento',
        tr: 'Son Ödeme Günü',
        hi: 'Due Day',
      );

  String dayOfEveryMonth(int day) => _v(
        en: 'Day $day of every month',
        ur: 'ہر ماہ day $day',
        ar: 'اليوم $day من كل شهر',
        fa: 'روز $day هر ماه',
        de: 'Tag $day jedes Monats',
        zh: '每月第 $day 天',
        fr: 'Jour $day de chaque mois',
        es: 'Día $day de cada mes',
        tr: 'Her ay $day. gün',
        hi: 'हर महीने day $day',
      );

  String get activeBill => _v(
        en: 'Active Bill',
        ur: 'Active Bill',
        ar: 'فاتورة نشطة',
        fa: 'قبض فعال',
        de: 'Aktive Rechnung',
        zh: '活跃账单',
        fr: 'Facture active',
        es: 'Factura activa',
        tr: 'Aktif Fatura',
        hi: 'Active Bill',
      );

  String get activeBillSubtitle => _v(
        en: 'Include this bill in monthly tracking',
        ur: 'اس bill کو monthly tracking میں include کریں',
        ar: 'إدراج هذه الفاتورة في التتبع الشهري',
        fa: 'این قبض را در پیگیری ماهانه قرار دهید',
        de: 'Diese Rechnung in monatliche Verfolgung aufnehmen',
        zh: '将此账单纳入月度跟踪',
        fr: 'Inclure cette facture dans le suivi mensuel',
        es: 'Incluir esta factura en seguimiento mensual',
        tr: 'Bu faturayı aylık takibe dahil et',
        hi: 'इस bill को monthly tracking में include करें',
      );

  String get noteOptional => _v(
        en: 'Note Optional',
        ur: 'Note Optional',
        ar: 'ملاحظة اختيارية',
        fa: 'یادداشت اختیاری',
        de: 'Notiz optional',
        zh: '备注（可选）',
        fr: 'Note facultative',
        es: 'Nota opcional',
        tr: 'Not isteğe bağlı',
        hi: 'Note Optional',
      );

  String get save => _v(
        en: 'Save',
        ur: 'Save',
        ar: 'حفظ',
        fa: 'ذخیره',
        de: 'Speichern',
        zh: '保存',
        fr: 'Enregistrer',
        es: 'Guardar',
        tr: 'Kaydet',
        hi: 'Save',
      );

  String get create => _v(
        en: 'Create',
        ur: 'Create',
        ar: 'إنشاء',
        fa: 'ایجاد',
        de: 'Erstellen',
        zh: '创建',
        fr: 'Créer',
        es: 'Crear',
        tr: 'Oluştur',
        hi: 'Create',
      );

  String get cancel => _v(
        en: 'Cancel',
        ur: 'منسوخ',
        ar: 'إلغاء',
        fa: 'لغو',
        de: 'Abbrechen',
        zh: '取消',
        fr: 'Annuler',
        es: 'Cancelar',
        tr: 'İptal',
        hi: 'रद्द करें',
      );

  String get enterBillTitle => _v(
        en: 'Please enter a bill title.',
        ur: 'براہ کرم bill title درج کریں۔',
        ar: 'يرجى إدخال عنوان الفاتورة.',
        fa: 'لطفاً عنوان قبض را وارد کنید.',
        de: 'Bitte geben Sie einen Rechnungstitel ein.',
        zh: '请输入账单标题。',
        fr: 'Veuillez saisir un titre de facture.',
        es: 'Introduce un título de factura.',
        tr: 'Lütfen fatura başlığı girin.',
        hi: 'कृपया bill title दर्ज करें।',
      );

  String get amountGreaterThanZero => _v(
        en: 'Amount must be greater than zero.',
        ur: 'Amount zero سے زیادہ ہونا چاہیے۔',
        ar: 'يجب أن يكون المبلغ أكبر من صفر.',
        fa: 'مبلغ باید بیشتر از صفر باشد.',
        de: 'Betrag muss größer als null sein.',
        zh: '金额必须大于零。',
        fr: 'Le montant doit être supérieur à zéro.',
        es: 'El importe debe ser mayor que cero.',
        tr: 'Tutar sıfırdan büyük olmalı.',
        hi: 'Amount zero से ज्यादा होना चाहिए।',
      );

  String get billCreated => _v(
        en: 'Recurring bill created successfully.',
        ur: 'Recurring bill کامیابی سے create ہو گیا۔',
        ar: 'تم إنشاء الفاتورة المتكررة بنجاح.',
        fa: 'قبض تکراری با موفقیت ایجاد شد.',
        de: 'Wiederkehrende Rechnung erfolgreich erstellt.',
        zh: '周期账单已成功创建。',
        fr: 'Facture récurrente créée.',
        es: 'Factura recurrente creada.',
        tr: 'Tekrarlayan fatura oluşturuldu.',
        hi: 'Recurring bill successfully create हो गया।',
      );

  String get billUpdated => _v(
        en: 'Recurring bill updated successfully.',
        ur: 'Recurring bill کامیابی سے update ہو گیا۔',
        ar: 'تم تحديث الفاتورة المتكررة بنجاح.',
        fa: 'قبض تکراری با موفقیت به‌روزرسانی شد.',
        de: 'Wiederkehrende Rechnung erfolgreich aktualisiert.',
        zh: '周期账单已成功更新。',
        fr: 'Facture récurrente mise à jour.',
        es: 'Factura recurrente actualizada.',
        tr: 'Tekrarlayan fatura güncellendi.',
        hi: 'Recurring bill successfully update हो गया۔',
      );

  String get deleteBillQuestion => _v(
        en: 'Delete Bill?',
        ur: 'Bill delete کریں؟',
        ar: 'حذف الفاتورة؟',
        fa: 'حذف قبض؟',
        de: 'Rechnung löschen?',
        zh: '删除账单？',
        fr: 'Supprimer la facture ?',
        es: '¿Eliminar factura?',
        tr: 'Fatura silinsin mi?',
        hi: 'Bill delete करें?',
      );

  String deleteBillMessage(String title) => _v(
        en: 'This will permanently delete "$title". This action cannot be undone.',
        ur:
            'یہ "$title" کو permanently delete کر دے گا۔ یہ action واپس نہیں ہو سکتا۔',
        ar:
            'سيؤدي هذا إلى حذف "$title" نهائياً. لا يمكن التراجع عن هذا الإجراء.',
        fa: 'این "$title" را برای همیشه حذف می‌کند. قابل بازگشت نیست.',
        de:
            'Dies löscht "$title" dauerhaft. Diese Aktion kann nicht rückgängig gemacht werden.',
        zh: '这将永久删除“$title”。此操作无法撤销。',
        fr: 'Cela supprimera définitivement "$title". Action irréversible.',
        es: 'Esto eliminará permanentemente "$title". No se puede deshacer.',
        tr: '"$title" kalıcı olarak silinecek. Geri alınamaz.',
        hi: 'यह "$title" को permanently delete कर देगा। वापस नहीं होगा।',
      );

  String get billDeleted => _v(
        en: 'Recurring bill deleted successfully.',
        ur: 'Recurring bill کامیابی سے delete ہو گیا۔',
        ar: 'تم حذف الفاتورة المتكررة بنجاح.',
        fa: 'قبض تکراری با موفقیت حذف شد.',
        de: 'Wiederkehrende Rechnung erfolgreich gelöscht.',
        zh: '周期账单已成功删除。',
        fr: 'Facture récurrente supprimée.',
        es: 'Factura recurrente eliminada.',
        tr: 'Tekrarlayan fatura silindi.',
        hi: 'Recurring bill successfully delete हो गया۔',
      );

  String get noRecurringBillsYet => _v(
        en: 'No recurring bills yet',
        ur: 'ابھی کوئی recurring bill نہیں',
        ar: 'لا توجد فواتير متكررة بعد',
        fa: 'هنوز قبض تکراری وجود ندارد',
        de: 'Noch keine wiederkehrenden Rechnungen',
        zh: '暂无周期账单',
        fr: 'Aucune facture récurrente',
        es: 'Aún no hay facturas recurrentes',
        tr: 'Henüz tekrarlayan fatura yok',
        hi: 'अभी कोई recurring bill नहीं',
      );

  String get emptyBillsMessage => _v(
        en:
            'Add monthly bills like rent, internet, subscriptions, gym, or loan payments.',
        ur:
            'Rent، internet، subscriptions، gym یا loan payments جیسے monthly bills add کریں۔',
        ar:
            'أضف فواتير شهرية مثل الإيجار والإنترنت والاشتراكات والنادي أو القروض.',
        fa:
            'قبض‌های ماهانه مثل اجاره، اینترنت، اشتراک‌ها، باشگاه یا قسط وام اضافه کنید.',
        de:
            'Fügen Sie monatliche Rechnungen wie Miete, Internet, Abos, Fitnessstudio oder Kredite hinzu.',
        zh: '添加租金、网络、订阅、健身房或贷款等月度账单。',
        fr:
            'Ajoutez des factures mensuelles comme loyer, internet, abonnements, salle de sport ou prêts.',
        es:
            'Añade facturas mensuales como renta, internet, suscripciones, gimnasio o préstamos.',
        tr:
            'Kira, internet, abonelik, spor salonu veya kredi ödemelerini ekleyin.',
        hi:
            'Rent, internet, subscriptions, gym या loan payments जैसे monthly bills add करें।',
      );

  String get createBill => _v(
        en: 'Create Bill',
        ur: 'Bill Create کریں',
        ar: 'إنشاء فاتورة',
        fa: 'ایجاد قبض',
        de: 'Rechnung erstellen',
        zh: '创建账单',
        fr: 'Créer une facture',
        es: 'Crear factura',
        tr: 'Fatura Oluştur',
        hi: 'Bill Create करें',
      );

  String get recurringBillsFailed => _v(
        en: 'Recurring bills failed to load',
        ur: 'Recurring bills load نہیں ہو سکے',
        ar: 'فشل تحميل الفواتير المتكررة',
        fa: 'قبض‌های تکراری بارگذاری نشد',
        de: 'Wiederkehrende Rechnungen konnten nicht geladen werden',
        zh: '周期账单加载失败',
        fr: 'Échec du chargement des factures',
        es: 'No se pudieron cargar las facturas',
        tr: 'Tekrarlayan faturalar yüklenemedi',
        hi: 'Recurring bills load نہیں ہوئے',
      );

  String paidFromRecurringBill(String monthKey) => _v(
        en: 'Paid from recurring bill for $monthKey.',
        ur: '$monthKey کے لیے recurring bill سے paid۔',
        ar: 'مدفوع من فاتورة متكررة لشهر $monthKey.',
        fa: 'پرداخت‌شده از قبض تکراری برای $monthKey.',
        de: 'Aus wiederkehrender Rechnung für $monthKey bezahlt.',
        zh: '来自 $monthKey 的周期账单支付。',
        fr: 'Payé depuis une facture récurrente pour $monthKey.',
        es: 'Pagado desde factura recurrente para $monthKey.',
        tr: '$monthKey için tekrarlayan faturadan ödendi.',
        hi: '$monthKey के लिए recurring bill से paid।',
      );

  String get billNote => _v(
        en: 'Bill note',
        ur: 'Bill note',
        ar: 'ملاحظة الفاتورة',
        fa: 'یادداشت قبض',
        de: 'Rechnungsnotiz',
        zh: '账单备注',
        fr: 'Note de facture',
        es: 'Nota de factura',
        tr: 'Fatura notu',
        hi: 'Bill note',
      );

  String categoryName(String value) {
    switch (value) {
      case 'Bills':
        return _v(
          en: 'Bills',
          ur: 'بلز',
          ar: 'فواتير',
          fa: 'قبض‌ها',
          de: 'Rechnungen',
          zh: '账单',
          fr: 'Factures',
          es: 'Facturas',
          tr: 'Faturalar',
          hi: 'बिल',
        );
      case 'Rent':
        return _v(
          en: 'Rent',
          ur: 'کرایہ',
          ar: 'الإيجار',
          fa: 'اجاره',
          de: 'Miete',
          zh: '租金',
          fr: 'Loyer',
          es: 'Renta',
          tr: 'Kira',
          hi: 'किराया',
        );
      case 'Internet':
        return _v(
          en: 'Internet',
          ur: 'انٹرنیٹ',
          ar: 'الإنترنت',
          fa: 'اینترنت',
          de: 'Internet',
          zh: '网络',
          fr: 'Internet',
          es: 'Internet',
          tr: 'İnternet',
          hi: 'इंटरनेट',
        );
      case 'Subscriptions':
        return _v(
          en: 'Subscriptions',
          ur: 'Subscriptions',
          ar: 'الاشتراكات',
          fa: 'اشتراک‌ها',
          de: 'Abonnements',
          zh: '订阅',
          fr: 'Abonnements',
          es: 'Suscripciones',
          tr: 'Abonelikler',
          hi: 'Subscriptions',
        );
      case 'Loan':
        return _v(
          en: 'Loan',
          ur: 'قرض',
          ar: 'قرض',
          fa: 'وام',
          de: 'Kredit',
          zh: '贷款',
          fr: 'Prêt',
          es: 'Préstamo',
          tr: 'Kredi',
          hi: 'लोन',
        );
      case 'Insurance':
        return _v(
          en: 'Insurance',
          ur: 'انشورنس',
          ar: 'التأمين',
          fa: 'بیمه',
          de: 'Versicherung',
          zh: '保险',
          fr: 'Assurance',
          es: 'Seguro',
          tr: 'Sigorta',
          hi: 'बीमा',
        );
      case 'Education':
        return _v(
          en: 'Education',
          ur: 'تعلیم',
          ar: 'التعليم',
          fa: 'آموزش',
          de: 'Bildung',
          zh: '教育',
          fr: 'Éducation',
          es: 'Educación',
          tr: 'Eğitim',
          hi: 'शिक्षा',
        );
      case 'Health':
        return _v(
          en: 'Health',
          ur: 'صحت',
          ar: 'الصحة',
          fa: 'سلامت',
          de: 'Gesundheit',
          zh: '健康',
          fr: 'Santé',
          es: 'Salud',
          tr: 'Sağlık',
          hi: 'स्वास्थ्य',
        );
      case 'Transport':
        return _v(
          en: 'Transport',
          ur: 'ٹرانسپورٹ',
          ar: 'النقل',
          fa: 'حمل‌ونقل',
          de: 'Transport',
          zh: '交通',
          fr: 'Transport',
          es: 'Transporte',
          tr: 'Ulaşım',
          hi: 'यातायात',
        );
      case 'Other':
      default:
        return _v(
          en: 'Other',
          ur: 'دیگر',
          ar: 'أخرى',
          fa: 'دیگر',
          de: 'Andere',
          zh: '其他',
          fr: 'Autre',
          es: 'Otro',
          tr: 'Diğer',
          hi: 'अन्य',
        );
    }
  }
}