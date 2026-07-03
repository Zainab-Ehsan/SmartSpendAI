import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../currency/providers/currency_providers.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/expense_model.dart';
import '../providers/expense_providers.dart';

final historyDisplayRateProvider =
    FutureProvider.autoDispose.family<double, String>(
  (ref, targetCurrency) async {
    if (targetCurrency == 'PKR') return 1;

    final currencyRepository = ref.watch(currencyRepositoryProvider);

    final exchangeRate = await currencyRepository.getExchangeRate(
      baseCurrency: 'PKR',
      targetCurrency: targetCurrency,
      amount: 1,
    );

    return exchangeRate.rate;
  },
);

class ExpenseHistoryScreen extends ConsumerStatefulWidget {
  const ExpenseHistoryScreen({super.key});

  @override
  ConsumerState<ExpenseHistoryScreen> createState() =>
      _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends ConsumerState<ExpenseHistoryScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  String _searchQuery = '';
  String _selectedTypeFilter = 'All';
  String _selectedCategoryFilter = 'All';

  final List<String> _typeFilters = const [
    'All',
    'Income',
    'Expense',
  ];

  final List<String> _categoryFilters = const [
    'All',
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Health',
    'Education',
    'Entertainment',
    'Travel',
    'Salary',
    'Freelance',
    'Business',
    'Gift',
    'Investment',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _selectedTypeFilter = 'All';
      _selectedCategoryFilter = 'All';
    });
  }

  List<ExpenseModel> _applyFilters(List<ExpenseModel> expenses) {
    return expenses.where((expense) {
      final query = _searchQuery.trim().toLowerCase();

      final matchesSearch = query.isEmpty ||
          expense.title.toLowerCase().contains(query) ||
          expense.category.toLowerCase().contains(query) ||
          (expense.note ?? '').toLowerCase().contains(query);

      final matchesType = _selectedTypeFilter == 'All' ||
          (_selectedTypeFilter == 'Income' &&
              expense.type == ExpenseType.income) ||
          (_selectedTypeFilter == 'Expense' &&
              expense.type == ExpenseType.expense);

      final matchesCategory = _selectedCategoryFilter == 'All' ||
          expense.category == _selectedCategoryFilter;

      return matchesSearch && matchesType && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _HistoryTexts(languageCode);

    final displayRateAsync = ref.watch(
      historyDisplayRateProvider(selectedCurrency),
    );
    final expensesAsync = ref.watch(recentExpensesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.history),
        actions: [
          IconButton(
            tooltip: t.clearFilters,
            onPressed: _clearFilters,
            icon: const Icon(Icons.filter_alt_off_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: displayRateAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => _ErrorState(
            message: error.toString(),
            t: t,
          ),
          data: (displayRate) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(recentExpensesProvider);
                ref.invalidate(historyDisplayRateProvider(selectedCurrency));

                await Future.delayed(
                  const Duration(milliseconds: 300),
                );
              },
              child: expensesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => _ErrorState(
                  message: error.toString(),
                  t: t,
                ),
                data: (expenses) {
                  final filteredExpenses = _applyFilters(expenses);

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 820,
                          ),
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: SlideTransition(
                              position: _slideAnimation,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _HistoryHeroCard(
                                    totalRecords: expenses.length,
                                    visibleRecords: filteredExpenses.length,
                                    selectedCurrency: selectedCurrency,
                                    t: t,
                                  ),

                                  const SizedBox(height: 16),

                                  _HistoryFiltersCard(
                                    searchController: _searchController,
                                    searchQuery: _searchQuery,
                                    selectedTypeFilter: _selectedTypeFilter,
                                    selectedCategoryFilter:
                                        _selectedCategoryFilter,
                                    typeFilters: _typeFilters,
                                    categoryFilters: _categoryFilters,
                                    onSearchChanged: (value) {
                                      setState(() {
                                        _searchQuery = value;
                                      });
                                    },
                                    onTypeChanged: (value) {
                                      if (value == null) return;

                                      setState(() {
                                        _selectedTypeFilter = value;
                                      });
                                    },
                                    onCategoryChanged: (value) {
                                      if (value == null) return;

                                      setState(() {
                                        _selectedCategoryFilter = value;
                                      });
                                    },
                                    onClearFilters: _clearFilters,
                                    t: t,
                                  ),

                                  const SizedBox(height: 16),

                                  _HistorySummaryCard(
                                    totalRecords: expenses.length,
                                    visibleRecords: filteredExpenses.length,
                                    selectedCurrency: selectedCurrency,
                                    t: t,
                                  ),

                                  const SizedBox(height: 16),

                                  if (expenses.isEmpty)
                                    _EmptyState(t: t)
                                  else if (filteredExpenses.isEmpty)
                                    _NoFilteredResultsState(t: t)
                                  else
                                    ...List.generate(
                                      filteredExpenses.length,
                                      (index) {
                                        final expense = filteredExpenses[index];

                                        return Padding(
                                          padding: EdgeInsets.only(
                                            bottom: index ==
                                                    filteredExpenses.length - 1
                                                ? 0
                                                : 12,
                                          ),
                                          child: _ExpenseTile(
                                            expense: expense,
                                            selectedCurrency: selectedCurrency,
                                            displayRate: displayRate,
                                            t: t,
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HistoryHeroCard extends StatelessWidget {
  final int totalRecords;
  final int visibleRecords;
  final String selectedCurrency;
  final _HistoryTexts t;

  const _HistoryHeroCard({
    required this.totalRecords,
    required this.visibleRecords,
    required this.selectedCurrency,
    required this.t,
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
            top: -34,
            end: -28,
            child: Container(
              height: 112,
              width: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.11),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -40,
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
                    height: 58,
                    width: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      t.history,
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
              const SizedBox(height: 16),
              Text(
                t.showingRecords(
                  visibleRecords: visibleRecords,
                  totalRecords: totalRecords,
                  currency: selectedCurrency,
                ),
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HistoryHeroChip(
                    icon: Icons.currency_exchange_rounded,
                    label: selectedCurrency,
                  ),
                  _HistoryHeroChip(
                    icon: Icons.filter_alt_rounded,
                    label: '$visibleRecords / $totalRecords',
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

class _HistoryHeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HistoryHeroChip({
    required this.icon,
    required this.label,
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
            label,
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

class _HistoryFiltersCard extends StatelessWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final String selectedTypeFilter;
  final String selectedCategoryFilter;
  final List<String> typeFilters;
  final List<String> categoryFilters;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onTypeChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onClearFilters;
  final _HistoryTexts t;

  const _HistoryFiltersCard({
    required this.searchController,
    required this.searchQuery,
    required this.selectedTypeFilter,
    required this.selectedCategoryFilter,
    required this.typeFilters,
    required this.categoryFilters,
    required this.onSearchChanged,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.onClearFilters,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.findRecordsQuickly,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            t.searchAndFilter,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              labelText: t.search,
              hintText: t.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: onClearFilters,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),

          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 520;

              if (isNarrow) {
                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedTypeFilter,
                      decoration: InputDecoration(
                        labelText: t.type,
                        prefixIcon: const Icon(Icons.swap_vert_rounded),
                      ),
                      items: typeFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(t.typeFilter(filter)),
                        );
                      }).toList(),
                      onChanged: onTypeChanged,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedCategoryFilter,
                      decoration: InputDecoration(
                        labelText: t.category,
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      items: categoryFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(t.categoryName(filter)),
                        );
                      }).toList(),
                      onChanged: onCategoryChanged,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedTypeFilter,
                      decoration: InputDecoration(
                        labelText: t.type,
                        prefixIcon: const Icon(Icons.swap_vert_rounded),
                      ),
                      items: typeFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(t.typeFilter(filter)),
                        );
                      }).toList(),
                      onChanged: onTypeChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedCategoryFilter,
                      decoration: InputDecoration(
                        labelText: t.category,
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      items: categoryFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(t.categoryName(filter)),
                        );
                      }).toList(),
                      onChanged: onCategoryChanged,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  final int totalRecords;
  final int visibleRecords;
  final String selectedCurrency;
  final _HistoryTexts t;

  const _HistorySummaryCard({
    required this.totalRecords,
    required this.visibleRecords,
    required this.selectedCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor:
                Theme.of(context).colorScheme.primary.withOpacity(0.10),
            child: Icon(
              Icons.receipt_long_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.records,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.showingRecords(
                    visibleRecords: visibleRecords,
                    totalRecords: totalRecords,
                    currency: selectedCurrency,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              selectedCurrency,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTile extends ConsumerStatefulWidget {
  final ExpenseModel expense;
  final String selectedCurrency;
  final double displayRate;
  final _HistoryTexts t;

  const _ExpenseTile({
    required this.expense,
    required this.selectedCurrency,
    required this.displayRate,
    required this.t,
  });

  @override
  ConsumerState<_ExpenseTile> createState() => _ExpenseTileState();
}

class _ExpenseTileState extends ConsumerState<_ExpenseTile> {
  bool _isDeleting = false;

  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(widget.t.deleteRecord),
          content: Text(widget.t.deleteRecordMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(widget.t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(widget.t.delete),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _deleteExpense() async {
    final shouldDelete = await _confirmDelete();

    if (!shouldDelete) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      await ref
          .read(expenseRepositoryProvider)
          .deleteExpense(widget.expense.id);

      ref.invalidate(recentExpensesProvider);
      ref.invalidate(currentMonthExpensesProvider);
      ref.invalidate(currentMonthSummaryProvider);
      ref.invalidate(displayMonthSummaryProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.t.recordDeleted),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });
    }
  }

  void _editExpense() {
    context.push(
      AppRoutes.editExpense,
      extra: widget.expense,
    );
  }

  @override
  Widget build(BuildContext context) {
    final expense = widget.expense;

    final isIncome = expense.type == ExpenseType.income;
    final amountPrefix = isIncome ? '+' : '-';

    final iconColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFEF4444);

    final icon =
        isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;

    final displayAmount = expense.convertedAmount * widget.displayRate;

    final showOriginalAmount = expense.currency != widget.selectedCurrency;

    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await _deleteExpense();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Icon(
          Icons.delete_rounded,
          color: Colors.white,
        ),
      ),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: iconColor.withOpacity(0.14),
                ),
              ),
              child: Icon(
                icon,
                color: iconColor,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: -0.1,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      _HistoryMetaChip(
                        icon: Icons.category_rounded,
                        label: widget.t.categoryName(expense.category),
                      ),
                      _HistoryMetaChip(
                        icon: Icons.calendar_month_rounded,
                        label: DateFormatter.readableDate(expense.date),
                      ),
                    ],
                  ),

                  if (expense.note != null && expense.note!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      expense.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],

                  if (expense.currency != expense.baseCurrency) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${widget.t.savedRate}: 1 ${expense.currency} = ${expense.exchangeRate.toStringAsFixed(4)} ${expense.baseCurrency}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 10),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$amountPrefix${CurrencyFormatter.format(
                    displayAmount,
                    symbol: widget.selectedCurrency,
                  )}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: iconColor,
                    letterSpacing: -0.2,
                  ),
                ),

                if (showOriginalAmount) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${widget.t.original}: ${CurrencyFormatter.format(
                      expense.amount,
                      symbol: expense.currency,
                    )}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 6),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: _editExpense,
                      borderRadius: BorderRadius.circular(999),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _isDeleting ? null : _deleteExpense,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: _isDeleting
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: Color(0xFFEF4444),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HistoryMetaChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withOpacity(0.70),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoFilteredResultsState extends StatelessWidget {
  final _HistoryTexts t;

  const _NoFilteredResultsState({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            t.noMatchingRecords,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.tryChangingFilters,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final _HistoryTexts t;

  const _EmptyState({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 54,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            t.noRecordsYet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.addFirstRecord,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final _HistoryTexts t;

  const _ErrorState({
    required this.message,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AppCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 12),
            Text(
              t.somethingWentWrong,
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
    );
  }
}

class _HistoryTexts {
  final String code;

  const _HistoryTexts(this.code);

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

  String get history => _v(
        en: 'History',
        ur: 'ہسٹری',
        ar: 'السجل',
        fa: 'تاریخچه',
        de: 'Verlauf',
        zh: '记录',
        fr: 'Historique',
        es: 'Historial',
        tr: 'Geçmiş',
        hi: 'इतिहास',
      );

  String get clearFilters => _v(
        en: 'Clear filters',
        ur: 'فلٹرز صاف کریں',
        ar: 'مسح الفلاتر',
        fa: 'پاک کردن فیلترها',
        de: 'Filter löschen',
        zh: '清除筛选',
        fr: 'Effacer les filtres',
        es: 'Borrar filtros',
        tr: 'Filtreleri temizle',
        hi: 'फ़िल्टर साफ़ करें',
      );

  String get findRecordsQuickly => _v(
        en: 'Find records quickly',
        ur: 'Records جلدی تلاش کریں',
        ar: 'اعثر على السجلات بسرعة',
        fa: 'رکوردها را سریع پیدا کنید',
        de: 'Einträge schnell finden',
        zh: '快速查找记录',
        fr: 'Trouver rapidement des enregistrements',
        es: 'Encuentra registros rápido',
        tr: 'Kayıtları hızlı bul',
        hi: 'Records जल्दी खोजें',
      );

  String get searchAndFilter => _v(
        en: 'Search and filter your income or expenses.',
        ur: 'اپنی income یا expenses search اور filter کریں۔',
        ar: 'ابحث وصفِّ الدخل أو المصروفات.',
        fa: 'درآمد یا هزینه‌ها را جستجو و فیلتر کنید.',
        de: 'Suchen und filtern Sie Einnahmen oder Ausgaben.',
        zh: '搜索并筛选收入或支出。',
        fr: 'Recherchez et filtrez vos revenus ou dépenses.',
        es: 'Busca y filtra tus ingresos o gastos.',
        tr: 'Gelir veya giderlerinizi arayın ve filtreleyin.',
        hi: 'अपनी income या expenses search और filter करें।',
      );

  String get search => _v(
        en: 'Search',
        ur: 'تلاش',
        ar: 'بحث',
        fa: 'جستجو',
        de: 'Suchen',
        zh: '搜索',
        fr: 'Rechercher',
        es: 'Buscar',
        tr: 'Ara',
        hi: 'खोजें',
      );

  String get searchHint => _v(
        en: 'Search title, category, or note',
        ur: 'Title, category یا note تلاش کریں',
        ar: 'ابحث عن العنوان أو الفئة أو الملاحظة',
        fa: 'عنوان، دسته یا یادداشت را جستجو کنید',
        de: 'Titel, Kategorie oder Notiz suchen',
        zh: '搜索标题、类别或备注',
        fr: 'Rechercher titre, catégorie ou note',
        es: 'Buscar título, categoría o nota',
        tr: 'Başlık, kategori veya not ara',
        hi: 'Title, category या note खोजें',
      );

  String get type => _v(
        en: 'Type',
        ur: 'قسم',
        ar: 'النوع',
        fa: 'نوع',
        de: 'Typ',
        zh: '类型',
        fr: 'Type',
        es: 'Tipo',
        tr: 'Tür',
        hi: 'प्रकार',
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

  String get records => _v(
        en: 'Records',
        ur: 'Records',
        ar: 'السجلات',
        fa: 'رکوردها',
        de: 'Einträge',
        zh: '记录',
        fr: 'Enregistrements',
        es: 'Registros',
        tr: 'Kayıtlar',
        hi: 'Records',
      );

  String showingRecords({
    required int visibleRecords,
    required int totalRecords,
    required String currency,
  }) {
    return _v(
      en: 'Showing $visibleRecords of $totalRecords records in $currency',
      ur:
          '$totalRecords میں سے $visibleRecords records $currency میں دکھائے جا رہے ہیں',
      ar: 'عرض $visibleRecords من $totalRecords سجلات بعملة $currency',
      fa: 'نمایش $visibleRecords از $totalRecords رکورد با $currency',
      de: '$visibleRecords von $totalRecords Einträgen in $currency',
      zh: '显示 $visibleRecords / $totalRecords 条记录，货币为 $currency',
      fr: '$visibleRecords sur $totalRecords enregistrements en $currency',
      es: 'Mostrando $visibleRecords de $totalRecords registros en $currency',
      tr: '$currency içinde $totalRecords kayıttan $visibleRecords gösteriliyor',
      hi: '$totalRecords में से $visibleRecords records $currency में दिख रहे हैं',
    );
  }

  String typeFilter(String value) {
    switch (value) {
      case 'Income':
        return _v(
          en: 'Income',
          ur: 'آمدنی',
          ar: 'الدخل',
          fa: 'درآمد',
          de: 'Einnahmen',
          zh: '收入',
          fr: 'Revenus',
          es: 'Ingresos',
          tr: 'Gelir',
          hi: 'आय',
        );
      case 'Expense':
        return _v(
          en: 'Expense',
          ur: 'خرچ',
          ar: 'مصروف',
          fa: 'هزینه',
          de: 'Ausgabe',
          zh: '支出',
          fr: 'Dépense',
          es: 'Gasto',
          tr: 'Gider',
          hi: 'खर्च',
        );
      case 'All':
      default:
        return _v(
          en: 'All',
          ur: 'سب',
          ar: 'الكل',
          fa: 'همه',
          de: 'Alle',
          zh: '全部',
          fr: 'Tous',
          es: 'Todo',
          tr: 'Tümü',
          hi: 'सभी',
        );
    }
  }

  String categoryName(String value) {
    switch (value) {
      case 'Food':
        return _v(
          en: 'Food',
          ur: 'کھانا',
          ar: 'طعام',
          fa: 'غذا',
          de: 'Essen',
          zh: '餐饮',
          fr: 'Nourriture',
          es: 'Comida',
          tr: 'Yemek',
          hi: 'भोजन',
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
      case 'Shopping':
        return _v(
          en: 'Shopping',
          ur: 'Shopping',
          ar: 'تسوق',
          fa: 'خرید',
          de: 'Einkaufen',
          zh: '购物',
          fr: 'Shopping',
          es: 'Compras',
          tr: 'Alışveriş',
          hi: 'खरीदारी',
        );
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
      case 'Entertainment':
        return _v(
          en: 'Entertainment',
          ur: 'تفریح',
          ar: 'ترفيه',
          fa: 'سرگرمی',
          de: 'Unterhaltung',
          zh: '娱乐',
          fr: 'Divertissement',
          es: 'Entretenimiento',
          tr: 'Eğlence',
          hi: 'मनोरंजन',
        );
      case 'Travel':
        return _v(
          en: 'Travel',
          ur: 'سفر',
          ar: 'سفر',
          fa: 'سفر',
          de: 'Reisen',
          zh: '旅行',
          fr: 'Voyage',
          es: 'Viaje',
          tr: 'Seyahat',
          hi: 'यात्रा',
        );
      case 'Salary':
        return _v(
          en: 'Salary',
          ur: 'تنخواہ',
          ar: 'راتب',
          fa: 'حقوق',
          de: 'Gehalt',
          zh: '工资',
          fr: 'Salaire',
          es: 'Salario',
          tr: 'Maaş',
          hi: 'वेतन',
        );
      case 'Freelance':
        return _v(
          en: 'Freelance',
          ur: 'Freelance',
          ar: 'عمل حر',
          fa: 'فریلنس',
          de: 'Freelance',
          zh: '自由职业',
          fr: 'Freelance',
          es: 'Freelance',
          tr: 'Freelance',
          hi: 'Freelance',
        );
      case 'Business':
        return _v(
          en: 'Business',
          ur: 'کاروبار',
          ar: 'عمل تجاري',
          fa: 'کسب‌وکار',
          de: 'Geschäft',
          zh: '商业',
          fr: 'Affaires',
          es: 'Negocio',
          tr: 'İş',
          hi: 'व्यवसाय',
        );
      case 'Gift':
        return _v(
          en: 'Gift',
          ur: 'تحفہ',
          ar: 'هدية',
          fa: 'هدیه',
          de: 'Geschenk',
          zh: '礼物',
          fr: 'Cadeau',
          es: 'Regalo',
          tr: 'Hediye',
          hi: 'उपहार',
        );
      case 'Investment':
        return _v(
          en: 'Investment',
          ur: 'سرمایہ کاری',
          ar: 'استثمار',
          fa: 'سرمایه‌گذاری',
          de: 'Investition',
          zh: '投资',
          fr: 'Investissement',
          es: 'Inversión',
          tr: 'Yatırım',
          hi: 'निवेश',
        );
      case 'Other':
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
      case 'All':
      default:
        return _v(
          en: 'All',
          ur: 'سب',
          ar: 'الكل',
          fa: 'همه',
          de: 'Alle',
          zh: '全部',
          fr: 'Tous',
          es: 'Todo',
          tr: 'Tümü',
          hi: 'सभी',
        );
    }
  }

  String get deleteRecord => _v(
        en: 'Delete record?',
        ur: 'Record delete کریں؟',
        ar: 'حذف السجل؟',
        fa: 'حذف رکورد؟',
        de: 'Eintrag löschen?',
        zh: '删除记录？',
        fr: 'Supprimer l’enregistrement ?',
        es: '¿Eliminar registro?',
        tr: 'Kayıt silinsin mi?',
        hi: 'Record delete करें?',
      );

  String get deleteRecordMessage => _v(
        en: 'This action cannot be undone.',
        ur: 'یہ action واپس نہیں ہو سکتا۔',
        ar: 'لا يمكن التراجع عن هذا الإجراء.',
        fa: 'این عمل قابل بازگشت نیست.',
        de: 'Diese Aktion kann nicht rückgängig gemacht werden.',
        zh: '此操作无法撤销。',
        fr: 'Cette action est irréversible.',
        es: 'Esta acción no se puede deshacer.',
        tr: 'Bu işlem geri alınamaz.',
        hi: 'यह action वापस नहीं हो सकता।',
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

  String get recordDeleted => _v(
        en: 'Record deleted successfully.',
        ur: 'Record کامیابی سے delete ہو گیا۔',
        ar: 'تم حذف السجل بنجاح.',
        fa: 'رکورد با موفقیت حذف شد.',
        de: 'Eintrag erfolgreich gelöscht.',
        zh: '记录已成功删除。',
        fr: 'Enregistrement supprimé avec succès.',
        es: 'Registro eliminado correctamente.',
        tr: 'Kayıt başarıyla silindi.',
        hi: 'Record सफलतापूर्वक delete हो गया।',
      );

  String get savedRate => _v(
        en: 'Saved rate',
        ur: 'Saved rate',
        ar: 'السعر المحفوظ',
        fa: 'نرخ ذخیره‌شده',
        de: 'Gespeicherter Kurs',
        zh: '保存汇率',
        fr: 'Taux enregistré',
        es: 'Tasa guardada',
        tr: 'Kayıtlı kur',
        hi: 'Saved rate',
      );

  String get original => _v(
        en: 'Original',
        ur: 'Original',
        ar: 'الأصلي',
        fa: 'اصلی',
        de: 'Original',
        zh: '原始',
        fr: 'Original',
        es: 'Original',
        tr: 'Orijinal',
        hi: 'Original',
      );

  String get noMatchingRecords => _v(
        en: 'No matching records',
        ur: 'کوئی matching record نہیں',
        ar: 'لا توجد سجلات مطابقة',
        fa: 'رکورد مطابقی وجود ندارد',
        de: 'Keine passenden Einträge',
        zh: '没有匹配记录',
        fr: 'Aucun enregistrement correspondant',
        es: 'No hay registros coincidentes',
        tr: 'Eşleşen kayıt yok',
        hi: 'कोई matching record नहीं',
      );

  String get tryChangingFilters => _v(
        en: 'Try changing your search or filters.',
        ur: 'Search یا filters تبدیل کر کے دیکھیں۔',
        ar: 'جرّب تغيير البحث أو الفلاتر.',
        fa: 'جستجو یا فیلترها را تغییر دهید.',
        de: 'Ändern Sie Suche oder Filter.',
        zh: '尝试更改搜索或筛选条件。',
        fr: 'Essayez de modifier la recherche ou les filtres.',
        es: 'Intenta cambiar la búsqueda o los filtros.',
        tr: 'Arama veya filtreleri değiştirin.',
        hi: 'Search या filters बदल कर देखें।',
      );

  String get noRecordsYet => _v(
        en: 'No records yet',
        ur: 'ابھی کوئی record نہیں',
        ar: 'لا توجد سجلات بعد',
        fa: 'هنوز رکوردی نیست',
        de: 'Noch keine Einträge',
        zh: '暂无记录',
        fr: 'Aucun enregistrement',
        es: 'Aún no hay registros',
        tr: 'Henüz kayıt yok',
        hi: 'अभी कोई record नहीं',
      );

  String get addFirstRecord => _v(
        en: 'Add your first income or expense and it will appear here.',
        ur: 'اپنی پہلی income یا expense شامل کریں، یہ یہاں نظر آئے گی۔',
        ar: 'أضف أول دخل أو مصروف وسيظهر هنا.',
        fa: 'اولین درآمد یا هزینه را اضافه کنید تا اینجا نمایش داده شود.',
        de: 'Fügen Sie Ihre erste Einnahme oder Ausgabe hinzu.',
        zh: '添加第一条收入或支出，它将显示在这里。',
        fr: 'Ajoutez votre premier revenu ou dépense.',
        es: 'Añade tu primer ingreso o gasto.',
        tr: 'İlk gelir veya giderinizi ekleyin.',
        hi: 'अपनी पहली income या expense जोड़ें, यह यहां दिखेगी।',
      );

  String get somethingWentWrong => _v(
        en: 'Something went wrong',
        ur: 'کچھ غلط ہو گیا',
        ar: 'حدث خطأ ما',
        fa: 'مشکلی پیش آمد',
        de: 'Etwas ist schiefgelaufen',
        zh: '出了点问题',
        fr: 'Une erreur est survenue',
        es: 'Algo salió mal',
        tr: 'Bir şeyler ters gitti',
        hi: 'कुछ गलत हो गया',
      );
}