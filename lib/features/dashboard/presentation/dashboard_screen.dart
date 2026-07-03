import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/summary_card.dart';
import '../../auth/providers/auth_providers.dart';
import '../../budget/providers/budget_providers.dart';
import '../../currency/providers/currency_providers.dart';
import '../../expenses/data/expense_model.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../../recurring/providers/recurring_bill_providers.dart';

final dashboardDisplayRateProvider =
    FutureProvider.autoDispose.family<double, String>((ref, targetCurrency) async {
  if (targetCurrency == 'PKR') return 1;

  final currencyRepository = ref.watch(currencyRepositoryProvider);

  final exchangeRate = await currencyRepository.getExchangeRate(
    baseCurrency: 'PKR',
    targetCurrency: targetCurrency,
    amount: 1,
  );

  return exchangeRate.rate;
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _DashboardTexts(languageCode);

    final summaryAsync = ref.watch(displayMonthSummaryProvider);
    final recentExpensesAsync = ref.watch(recentExpensesProvider);
    final monthlyExpensesAsync = ref.watch(currentMonthExpensesProvider);
    final displayRateAsync = ref.watch(
      dashboardDisplayRateProvider(selectedCurrency),
    );
    final budgetStatus = ref.watch(budgetStatusProvider);
    final recurringBillsSummary = ref.watch(recurringBillsSummaryProvider);

    final summary = summaryAsync.when(
      data: (value) => value,
      loading: () {
        return MonthlyExpenseSummary(
          income: 0,
          expense: 0,
          balance: 0,
          currency: selectedCurrency,
          isLoading: true,
        );
      },
      error: (_, __) {
        return MonthlyExpenseSummary(
          income: 0,
          expense: 0,
          balance: 0,
          currency: selectedCurrency,
          hasError: true,
        );
      },
    );

    final quickActions = [
      _DashboardAction(
        title: t.addRecord,
        subtitle: t.incomeOrExpense,
        icon: Icons.add_card_rounded,
        route: AppRoutes.addExpense,
      ),
      _DashboardAction(
        title: t.analytics,
        subtitle: t.spendingInsights,
        icon: Icons.analytics_rounded,
        route: AppRoutes.analytics,
      ),
      _DashboardAction(
        title: t.currencyRates,
        subtitle: t.liveExchange,
        icon: Icons.currency_exchange_rounded,
        route: AppRoutes.currencyExchange,
      ),
      _DashboardAction(
        title: t.budget,
        subtitle: t.setLimits,
        icon: Icons.savings_rounded,
        route: AppRoutes.budget,
      ),
      _DashboardAction(
        title: t.savingsGoals,
        subtitle: t.trackProgress,
        icon: Icons.flag_rounded,
        route: AppRoutes.savingsGoals,
      ),
      _DashboardAction(
        title: t.recurringBills,
        subtitle: t.monthlyPayments,
        icon: Icons.event_repeat_rounded,
        route: AppRoutes.recurringBills,
      ),
      _DashboardAction(
        title: t.scanReceipt,
        subtitle: t.receiptEntry,
        icon: Icons.document_scanner_rounded,
        route: AppRoutes.receiptScanner,
      ),
      _DashboardAction(
        title: t.reports,
        subtitle: t.exportPdf,
        icon: Icons.picture_as_pdf_rounded,
        route: AppRoutes.reports,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(t.appTitle),
        actions: [
          IconButton(
            tooltip: t.profile,
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline_rounded),
          ),
          IconButton(
            tooltip: t.logout,
            onPressed: () async {
              await ref.read(authRepositoryProvider).logout();

              if (context.mounted) {
                context.go(AppRoutes.login);
              }
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(displayMonthSummaryProvider);
            ref.invalidate(currentMonthExpensesProvider);
            ref.invalidate(recentExpensesProvider);
            ref.invalidate(currentMonthBudgetProvider);
            ref.invalidate(budgetStatusProvider);
            ref.invalidate(recurringBillsProvider);
            ref.invalidate(recurringBillsSummaryProvider);
            ref.invalidate(dashboardDisplayRateProvider(selectedCurrency));

            await Future.delayed(
              const Duration(milliseconds: 300),
            );
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _WelcomeHeader(t: t),

              const SizedBox(height: AppSpacing.lg),

              if (summary.isLoading ||
                  budgetStatus.isLoading ||
                  recurringBillsSummary.isLoading ||
                  displayRateAsync.isLoading) ...[
                const LinearProgressIndicator(minHeight: 3),
                const SizedBox(height: AppSpacing.md),
              ],

              if (summary.hasError) ...[
                _DashboardErrorCard(t: t),
                const SizedBox(height: AppSpacing.md),
              ],

              _BalanceOverviewCard(
                balance: summary.balance,
                income: summary.income,
                expense: summary.expense,
                currency: summary.currency,
                t: t,
              ),

              const SizedBox(height: AppSpacing.lg),

              Row(
                children: [
                  Expanded(
                    child: SummaryCard(
                      title: t.income,
                      amount: CurrencyFormatter.format(
                        summary.income,
                        symbol: summary.currency,
                      ),
                      icon: Icons.arrow_downward_rounded,
                      iconColor: const Color(0xFF16A34A),
                      subtitle: t.thisMonth,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SummaryCard(
                      title: t.expenses,
                      amount: CurrencyFormatter.format(
                        summary.expense,
                        symbol: summary.currency,
                      ),
                      icon: Icons.arrow_upward_rounded,
                      iconColor: const Color(0xFFEF4444),
                      subtitle: t.thisMonth,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.lg),

              _DashboardBudgetCard(
                status: budgetStatus,
                onTap: () => context.push(AppRoutes.budget),
                t: t,
              ),

              const SizedBox(height: AppSpacing.lg),

              _DashboardRecurringBillsCard(
                summary: recurringBillsSummary,
                onTap: () => context.push(AppRoutes.recurringBills),
                t: t,
              ),

              const SizedBox(height: AppSpacing.lg),

              SectionHeader(
                title: t.smartAiInsights,
                actionText: t.analytics,
                onActionTap: () => context.push(AppRoutes.analytics),
              ),

              const SizedBox(height: AppSpacing.sm),

              displayRateAsync.when(
                loading: () => _SmartAiInsightsLoadingCard(t: t),
                error: (error, _) => _SmartAiInsightsErrorCard(
                  message: error.toString(),
                ),
                data: (displayRate) {
                  return monthlyExpensesAsync.when(
                    loading: () => _SmartAiInsightsLoadingCard(t: t),
                    error: (error, _) => _SmartAiInsightsErrorCard(
                      message: error.toString(),
                    ),
                    data: (records) {
                      return _SmartAiInsightsCard(
                        summary: summary,
                        budgetStatus: budgetStatus,
                        records: records,
                        displayRate: displayRate,
                        currency: selectedCurrency,
                        t: t,
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: AppSpacing.lg),

              SectionHeader(
                title: t.quickActions,
                actionText: t.history,
                onActionTap: () => context.push(AppRoutes.expenseHistory),
              ),

              const SizedBox(height: AppSpacing.sm),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: quickActions.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.md,
                  crossAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.08,
                ),
                itemBuilder: (context, index) {
                  final action = quickActions[index];

                  return _QuickActionCard(
                    action: action,
                    onTap: () => context.push(action.route),
                  );
                },
              ),

              const SizedBox(height: AppSpacing.lg),

              SectionHeader(
                title: t.recentActivity,
                actionText: t.viewAll,
                onActionTap: () => context.push(AppRoutes.expenseHistory),
              ),

              const SizedBox(height: AppSpacing.sm),

              displayRateAsync.when(
                loading: () => _RecentActivityLoadingCard(t: t),
                error: (error, _) => _RecentActivityErrorCard(
                  message: error.toString(),
                ),
                data: (displayRate) {
                  return recentExpensesAsync.when(
                    loading: () => _RecentActivityLoadingCard(t: t),
                    error: (error, _) => _RecentActivityErrorCard(
                      message: error.toString(),
                    ),
                    data: (expenses) {
                      if (expenses.isEmpty) {
                        return _EmptyRecentActivityCard(t: t);
                      }

                      final recentItems = expenses.take(4).toList();

                      return Column(
                        children: [
                          for (int index = 0;
                              index < recentItems.length;
                              index++) ...[
                            _RecentExpenseTile(
                              expense: recentItems[index],
                              selectedCurrency: selectedCurrency,
                              displayRate: displayRate,
                              t: t,
                            ),
                            if (index != recentItems.length - 1)
                              const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends ConsumerWidget {
  final _DashboardTexts t;

  const _WelcomeHeader({
    required this.t,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(firebaseAuthProvider).currentUser;
    final name = user?.displayName;

    final displayName = name == null || name.trim().isEmpty
        ? t.there
        : name.trim();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(22),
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
              color: const Color(0xFF0F766E).withOpacity(0.24),
              blurRadius: 30,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -36,
              end: -28,
              child: _DashboardGlowCircle(
                size: 118,
                color: Colors.white.withOpacity(0.12),
              ),
            ),
            PositionedDirectional(
              bottom: -42,
              start: -34,
              child: _DashboardGlowCircle(
                size: 104,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.22),
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_graph_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${t.hello}, $displayName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t.appTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  t.moneyOverview,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _DashboardHeroChip(
                      icon: Icons.calendar_month_rounded,
                      label: t.thisMonth,
                    ),
                    _DashboardHeroChip(
                      icon: Icons.psychology_rounded,
                      label: t.smartAiInsights,
                    ),
                    _DashboardHeroChip(
                      icon: Icons.savings_rounded,
                      label: t.budget,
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

class _DashboardGlowCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _DashboardGlowCircle({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

class _DashboardHeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DashboardHeroChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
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
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceOverviewCard extends StatelessWidget {
  final double balance;
  final double income;
  final double expense;
  final String currency;
  final _DashboardTexts t;

  const _BalanceOverviewCard({
    required this.balance,
    required this.income,
    required this.expense,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = balance >= 0;
    final statusColor =
        isPositive ? const Color(0xFF22C55E) : const Color(0xFFF97316);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(
            scale: 0.96 + (0.04 * value),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF0F172A),
              Color(0xFF0F766E),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.22),
              blurRadius: 28,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -45,
              end: -35,
              child: _DashboardGlowCircle(
                size: 130,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            PositionedDirectional(
              bottom: -30,
              end: 45,
              child: _DashboardGlowCircle(
                size: 62,
                color: Colors.white.withOpacity(0.06),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.monthlyBalance,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.72),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withOpacity(0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPositive
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: statusColor,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            t.thisMonth,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    CurrencyFormatter.format(
                      balance,
                      symbol: currency,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _getBalanceMessage(
                    balance: balance,
                    income: income,
                    expense: expense,
                  ),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _DashboardMetricPill(
                        title: t.income,
                        amount: CurrencyFormatter.format(
                          income,
                          symbol: currency,
                        ),
                        icon: Icons.arrow_downward_rounded,
                        color: const Color(0xFF22C55E),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DashboardMetricPill(
                        title: t.expenses,
                        amount: CurrencyFormatter.format(
                          expense,
                          symbol: currency,
                        ),
                        icon: Icons.arrow_upward_rounded,
                        color: const Color(0xFFFB7185),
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

  String _getBalanceMessage({
    required double balance,
    required double income,
    required double expense,
  }) {
    if (income == 0 && expense == 0) {
      return t.startAddingRecords;
    }

    if (balance >= 0) {
      return t.spendingWithinIncome;
    }

    return t.expensesHigherThanIncome;
  }
}

class _DashboardMetricPill extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  const _DashboardMetricPill({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.13),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardBudgetCard extends StatelessWidget {
  final BudgetStatus status;
  final VoidCallback onTap;
  final _DashboardTexts t;

  const _DashboardBudgetCard({
    required this.status,
    required this.onTap,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    if (status.isLoading) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 14),
            Text(
              t.loadingBudgetStatus,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (status.hasError) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t.couldNotLoadBudget,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!status.hasBudget) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withOpacity(0.10),
              child: Icon(
                Icons.savings_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.noMonthlyBudgetSet,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.tapToSetBudget,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
    }

    Color statusColor = const Color(0xFF16A34A);
    IconData statusIcon = Icons.check_circle_rounded;
    String title = t.budgetHealthy;
    String message = t.budgetHealthyMessage;

    if (status.isOverLimit) {
      statusColor = const Color(0xFFEF4444);
      statusIcon = Icons.warning_rounded;
      title = t.budgetExceeded;
      message = t.budgetExceededMessage;
    } else if (status.isNearLimit) {
      statusColor = const Color(0xFFF59E0B);
      statusIcon = Icons.warning_amber_rounded;
      title = t.nearBudgetLimit;
      message = t.nearBudgetMessage;
    }

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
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
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 10,
              color: statusColor.withOpacity(0.12),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: status.displayRatio,
                child: Container(
                  color: statusColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${(status.usedRatio * 100).toStringAsFixed(0)}% ${t.used} • ${CurrencyFormatter.format(status.remaining, symbol: status.currency)} ${t.remaining}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardRecurringBillsCard extends StatelessWidget {
  final RecurringBillsSummary summary;
  final VoidCallback onTap;
  final _DashboardTexts t;

  const _DashboardRecurringBillsCard({
    required this.summary,
    required this.onTap,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    if (summary.isLoading) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 14),
            Text(
              t.loadingRecurringBills,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (summary.hasError) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t.couldNotLoadRecurringBills,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
    }

    Color statusColor = const Color(0xFF16A34A);
    IconData statusIcon = Icons.event_repeat_rounded;
    String title = t.noRecurringBills;
    String monthlyCost = t.addRecurringBillsMessage;
    String message = '';

    if (summary.activeBills > 0) {
      final billLabel = summary.activeBills == 1 ? t.bill : t.bills;

      title = '${summary.activeBills} ${t.activeRecurring} $billLabel';
      monthlyCost = '${t.monthlyFixedCost}: ${_formatCurrencyTotals(
        summary.activeTotalsByCurrency,
      )}';
      message =
          '${summary.paidThisMonthBills} ${t.paidThisMonth} • ${summary.upcomingBills} ${t.dueSoon}';

      if (summary.upcomingBills > 0) {
        statusColor = const Color(0xFFF59E0B);
        statusIcon = Icons.schedule_rounded;
      }

      if (summary.paidThisMonthBills == summary.activeBills &&
          summary.activeBills > 0) {
        statusColor = const Color(0xFF16A34A);
        statusIcon = Icons.verified_rounded;
      }
    }

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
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
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  monthlyCost,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }

  String _formatCurrencyTotals(Map<String, double> totals) {
    if (totals.isEmpty) {
      return '0';
    }

    final entries = totals.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return entries.map((entry) {
      return CurrencyFormatter.format(
        entry.value,
        symbol: entry.key,
      );
    }).join(' • ');
  }
}

class _SmartAiInsightsCard extends StatelessWidget {
  final MonthlyExpenseSummary summary;
  final BudgetStatus budgetStatus;
  final List<ExpenseModel> records;
  final double displayRate;
  final String currency;
  final _DashboardTexts t;

  const _SmartAiInsightsCard({
    required this.summary,
    required this.budgetStatus,
    required this.records,
    required this.displayRate,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final insights = _buildInsights();
    final healthScore = _calculateHealthScore();
    final healthColor = _scoreColor(healthScore);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.primary.withOpacity(0.10),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.aiMoneyHealth,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      t.personalizedInsights,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: healthColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$healthScore/100',
                  style: TextStyle(
                    color: healthColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _HealthScoreBar(
            score: healthScore,
            color: healthColor,
          ),

          const SizedBox(height: 8),

          Text(
            t.scoreMessage(healthScore),
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 18),

          for (int index = 0; index < insights.length; index++) ...[
            _SmartInsightTile(
              item: insights[index],
            ),
            if (index != insights.length - 1)
              const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  List<_SmartInsightItem> _buildInsights() {
    final items = <_SmartInsightItem>[];

    final expenseRecords = records.where(
      (record) => record.type == ExpenseType.expense,
    );

    final incomeRecords = records.where(
      (record) => record.type == ExpenseType.income,
    );

    if (records.isEmpty) {
      return [
        _SmartInsightItem(
          title: t.startTracking,
          message: t.startTrackingMessage,
          icon: Icons.add_chart_rounded,
          color: const Color(0xFF0F766E),
        ),
        _SmartInsightItem(
          title: t.createMonthlyBudget,
          message: t.createMonthlyBudgetMessage,
          icon: Icons.savings_rounded,
          color: const Color(0xFF2563EB),
        ),
        _SmartInsightItem(
          title: t.smartTipOfMonth,
          message: t.smartTipMessage,
          icon: Icons.lightbulb_outline_rounded,
          color: const Color(0xFFF59E0B),
        ),
      ];
    }

    if (budgetStatus.hasBudget) {
      if (budgetStatus.isOverLimit) {
        items.add(
          _SmartInsightItem(
            title: t.budgetExceeded,
            message: t.aiBudgetExceededMessage,
            icon: Icons.warning_rounded,
            color: const Color(0xFFEF4444),
          ),
        );
      } else if (budgetStatus.isNearLimit) {
        items.add(
          _SmartInsightItem(
            title: t.nearBudgetLimit,
            message:
                '${t.youHaveUsed} ${(budgetStatus.usedRatio * 100).toStringAsFixed(0)}% ${t.ofYourBudgetSlowSpending}',
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFF59E0B),
          ),
        );
      } else {
        items.add(
          _SmartInsightItem(
            title: t.budgetLooksHealthy,
            message:
                '${t.youAreStillWithinBudget} ${CurrencyFormatter.format(budgetStatus.remaining, symbol: budgetStatus.currency)} ${t.remaining}.',
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF16A34A),
          ),
        );
      }
    } else {
      items.add(
        _SmartInsightItem(
          title: t.budgetMissing,
          message: t.budgetMissingMessage,
          icon: Icons.savings_outlined,
          color: const Color(0xFF2563EB),
        ),
      );
    }

    if (summary.income > 0) {
      final ratio = summary.expense / summary.income;

      if (ratio >= 1) {
        items.add(
          _SmartInsightItem(
            title: t.expensesAboveIncome,
            message: t.expensesAboveIncomeMessage,
            icon: Icons.trending_down_rounded,
            color: const Color(0xFFEF4444),
          ),
        );
      } else if (ratio >= 0.8) {
        items.add(
          _SmartInsightItem(
            title: t.highSpendingRatio,
            message:
                '${t.youHaveUsed} ${(ratio * 100).toStringAsFixed(0)}% ${t.ofYourIncomeKeepBelow}',
            icon: Icons.speed_rounded,
            color: const Color(0xFFF59E0B),
          ),
        );
      } else if (ratio <= 0.5) {
        items.add(
          _SmartInsightItem(
            title: t.strongSavingPosition,
            message: t.strongSavingMessage,
            icon: Icons.savings_rounded,
            color: const Color(0xFF16A34A),
          ),
        );
      } else {
        items.add(
          _SmartInsightItem(
            title: t.spendingControlled,
            message:
                '${t.yourExpensesAreAbout} ${(ratio * 100).toStringAsFixed(0)}% ${t.ofIncomeMonitorCategory}',
            icon: Icons.insights_rounded,
            color: const Color(0xFF0F766E),
          ),
        );
      }
    } else if (summary.expense > 0 && incomeRecords.isEmpty) {
      items.add(
        _SmartInsightItem(
          title: t.incomeNotRecorded,
          message: t.incomeNotRecordedMessage,
          icon: Icons.account_balance_wallet_outlined,
          color: const Color(0xFFF59E0B),
        ),
      );
    }

    final categoryTotals = _buildCategoryTotals();
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sortedCategories.isNotEmpty) {
      final topCategory = sortedCategories.first;
      final totalExpense = categoryTotals.values.fold<double>(
        0,
        (sum, value) => sum + value,
      );

      final percentage = totalExpense <= 0
          ? 0
          : (topCategory.value / totalExpense) * 100;

      items.add(
        _SmartInsightItem(
          title: '${t.topCategory}: ${topCategory.key}',
          message:
              '${CurrencyFormatter.format(topCategory.value, symbol: currency)} ${t.spentHere}, ${t.about} ${percentage.toStringAsFixed(0)}% ${t.ofMonthlyExpenses}. ${t.categoryAdvice(topCategory.key)}',
          icon: Icons.category_rounded,
          color: const Color(0xFF7C3AED),
        ),
      );
    }

    if (summary.balance > 0) {
      items.add(
        _SmartInsightItem(
          title: t.possibleSavingAmount,
          message:
              '${t.youCurrentlyHave} ${CurrencyFormatter.format(summary.balance, symbol: currency)} ${t.leftConsiderSaving}',
          icon: Icons.account_balance_rounded,
          color: const Color(0xFF16A34A),
        ),
      );
    }

    if (expenseRecords.length >= 8) {
      items.add(
        _SmartInsightItem(
          title: t.smartTipOfMonth,
          message: t.severalExpenseEntriesTip,
          icon: Icons.lightbulb_outline_rounded,
          color: const Color(0xFFF59E0B),
        ),
      );
    } else {
      items.add(
        _SmartInsightItem(
          title: t.smartTipOfMonth,
          message: t.addExpensesRegularlyTip,
          icon: Icons.lightbulb_outline_rounded,
          color: const Color(0xFFF59E0B),
        ),
      );
    }

    return items.take(5).toList();
  }

  Map<String, double> _buildCategoryTotals() {
    final totals = <String, double>{};

    for (final record in records) {
      if (record.type != ExpenseType.expense) continue;

      final displayAmount = record.convertedAmount * displayRate;

      totals[record.category] =
          (totals[record.category] ?? 0) + displayAmount;
    }

    return totals;
  }

  int _calculateHealthScore() {
    if (summary.income == 0 && summary.expense == 0) {
      return 35;
    }

    var score = 50;

    if (summary.income > 0) {
      final ratio = summary.expense / summary.income;

      if (ratio < 0.5) {
        score += 25;
      } else if (ratio < 0.7) {
        score += 18;
      } else if (ratio < 0.9) {
        score += 8;
      } else if (ratio < 1) {
        score -= 5;
      } else {
        score -= 22;
      }
    } else if (summary.expense > 0) {
      score -= 15;
    }

    if (summary.balance >= 0) {
      score += 10;
    } else {
      score -= 15;
    }

    if (budgetStatus.hasBudget) {
      if (budgetStatus.isOverLimit) {
        score -= 20;
      } else if (budgetStatus.isNearLimit) {
        score -= 8;
      } else {
        score += 12;
      }
    } else {
      score -= 5;
    }

    if (records.length >= 5) {
      score += 6;
    }

    return score.clamp(0, 100).round();
  }

  Color _scoreColor(int score) {
    if (score >= 75) return const Color(0xFF16A34A);
    if (score >= 50) return const Color(0xFFF59E0B);

    return const Color(0xFFEF4444);
  }
}

class _HealthScoreBar extends StatelessWidget {
  final int score;
  final Color color;

  const _HealthScoreBar({
    required this.score,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 10,
        color: color.withOpacity(0.12),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: score / 100,
          child: Container(
            color: color,
          ),
        ),
      ),
    );
  }
}

class _SmartInsightTile extends StatelessWidget {
  final _SmartInsightItem item;

  const _SmartInsightTile({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: item.color.withOpacity(0.14),
            child: Icon(
              item.icon,
              color: item.color,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.message,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartInsightItem {
  final String title;
  final String message;
  final IconData icon;
  final Color color;

  const _SmartInsightItem({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
  });
}

class _SmartAiInsightsLoadingCard extends StatelessWidget {
  final _DashboardTexts t;

  const _SmartAiInsightsLoadingCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 14),
          Text(
            t.generatingSmartInsights,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartAiInsightsErrorCard extends StatelessWidget {
  final String message;

  const _SmartAiInsightsErrorCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message.replaceFirst('Exception: ', ''),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final _DashboardAction action;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -24,
            end: -24,
            child: Container(
              height: 72,
              width: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primary.withOpacity(0.06),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary,
                          const Color(0xFF14B8A6),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withOpacity(0.20),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      action.icon,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: colorScheme.onSurfaceVariant.withOpacity(0.55),
                    size: 18,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                action.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                action.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentExpenseTile extends StatelessWidget {
  final ExpenseModel expense;
  final String selectedCurrency;
  final double displayRate;
  final _DashboardTexts t;

  const _RecentExpenseTile({
    required this.expense,
    required this.selectedCurrency,
    required this.displayRate,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = expense.type == ExpenseType.income;

    final iconColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFEF4444);

    final icon =
        isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;

    final prefix = isIncome ? '+' : '-';

    final displayAmount = expense.convertedAmount * displayRate;
    final showOriginalAmount = expense.currency != selectedCurrency;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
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
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _RecentMetaChip(
                      icon: Icons.category_rounded,
                      label: expense.category,
                    ),
                    _RecentMetaChip(
                      icon: Icons.calendar_month_rounded,
                      label: DateFormatter.readableDate(expense.date),
                    ),
                  ],
                ),
                if (expense.currency != expense.baseCurrency) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${t.savedRate}: 1 ${expense.currency} = ${expense.exchangeRate.toStringAsFixed(4)} ${expense.baseCurrency}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix${CurrencyFormatter.format(
                  displayAmount,
                  symbol: selectedCurrency,
                )}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: iconColor,
                  letterSpacing: -0.2,
                ),
              ),
              if (showOriginalAmount) ...[
                const SizedBox(height: 4),
                Text(
                  '${t.original}: ${CurrencyFormatter.format(
                    expense.amount,
                    symbol: expense.currency,
                  )}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _RecentMetaChip({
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

class _EmptyRecentActivityCard extends StatelessWidget {
  final _DashboardTexts t;

  const _EmptyRecentActivityCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 42,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            t.noRecordsYet,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.addFirstRecordMessage,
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

class _RecentActivityLoadingCard extends StatelessWidget {
  final _DashboardTexts t;

  const _RecentActivityLoadingCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 14),
          Text(
            t.loadingRecentActivity,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentActivityErrorCard extends StatelessWidget {
  final String message;

  const _RecentActivityErrorCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message.replaceFirst('Exception: ', ''),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardErrorCard extends StatelessWidget {
  final _DashboardTexts t;

  const _DashboardErrorCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFF59E0B),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.couldNotLoadMonthlySummary,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardAction {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;

  const _DashboardAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });
}

class _DashboardTexts {
  final String code;

  const _DashboardTexts(this.code);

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

  String get appTitle => 'SmartSpend AI';

  String get profile => _v(
        en: 'Profile',
        ur: 'پروفائل',
        ar: 'الملف الشخصي',
        fa: 'پروفایل',
        de: 'Profil',
        zh: '个人资料',
        fr: 'Profil',
        es: 'Perfil',
        tr: 'Profil',
        hi: 'प्रोफ़ाइल',
      );

  String get logout => _v(
        en: 'Logout',
        ur: 'لاگ آؤٹ',
        ar: 'تسجيل الخروج',
        fa: 'خروج',
        de: 'Abmelden',
        zh: '退出登录',
        fr: 'Déconnexion',
        es: 'Cerrar sesión',
        tr: 'Çıkış',
        hi: 'लॉग आउट',
      );

  String get hello => _v(
        en: 'Hello',
        ur: 'ہیلو',
        ar: 'مرحباً',
        fa: 'سلام',
        de: 'Hallo',
        zh: '你好',
        fr: 'Bonjour',
        es: 'Hola',
        tr: 'Merhaba',
        hi: 'नमस्ते',
      );

  String get there => _v(
        en: 'there',
        ur: 'دوست',
        ar: 'هناك',
        fa: 'دوست',
        de: 'dort',
        zh: '你好',
        fr: 'vous',
        es: 'amigo',
        tr: 'orada',
        hi: 'दोस्त',
      );

  String get moneyOverview => _v(
        en: 'Your money overview',
        ur: 'آپ کے پیسوں کا خلاصہ',
        ar: 'نظرة عامة على أموالك',
        fa: 'نمای کلی پول شما',
        de: 'Ihre Geldübersicht',
        zh: '你的资金概览',
        fr: 'Aperçu de votre argent',
        es: 'Resumen de tu dinero',
        tr: 'Para genel bakışınız',
        hi: 'आपके पैसों का सारांश',
      );

  String get monthlyBalance => _v(
        en: 'Monthly Balance',
        ur: 'ماہانہ بیلنس',
        ar: 'الرصيد الشهري',
        fa: 'مانده ماهانه',
        de: 'Monatlicher Saldo',
        zh: '月度余额',
        fr: 'Solde mensuel',
        es: 'Saldo mensual',
        tr: 'Aylık Bakiye',
        hi: 'मासिक बैलेंस',
      );

  String get income => _v(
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

  String get expenses => _v(
        en: 'Expenses',
        ur: 'اخراجات',
        ar: 'المصروفات',
        fa: 'هزینه‌ها',
        de: 'Ausgaben',
        zh: '支出',
        fr: 'Dépenses',
        es: 'Gastos',
        tr: 'Giderler',
        hi: 'खर्च',
      );

  String get thisMonth => _v(
        en: 'This month',
        ur: 'اس ماہ',
        ar: 'هذا الشهر',
        fa: 'این ماه',
        de: 'Diesen Monat',
        zh: '本月',
        fr: 'Ce mois-ci',
        es: 'Este mes',
        tr: 'Bu ay',
        hi: 'इस महीने',
      );

  String get startAddingRecords => _v(
        en: 'Start adding records to see monthly insights.',
        ur: 'ماہانہ insights دیکھنے کے لیے records شامل کرنا شروع کریں۔',
        ar: 'ابدأ بإضافة السجلات لرؤية الرؤى الشهرية.',
        fa: 'برای دیدن تحلیل ماهانه، ثبت رکوردها را شروع کنید.',
        de: 'Fügen Sie Einträge hinzu, um monatliche Einblicke zu sehen.',
        zh: '开始添加记录以查看月度分析。',
        fr: 'Ajoutez des enregistrements pour voir les analyses mensuelles.',
        es: 'Empieza a añadir registros para ver análisis mensuales.',
        tr: 'Aylık içgörüler için kayıt eklemeye başlayın.',
        hi: 'मासिक जानकारी देखने के लिए रिकॉर्ड जोड़ना शुरू करें।',
      );

  String get spendingWithinIncome => _v(
        en: 'You are spending within your income this month.',
        ur: 'آپ اس ماہ اپنی آمدنی کے اندر خرچ کر رہے ہیں۔',
        ar: 'أنت تنفق ضمن دخلك هذا الشهر.',
        fa: 'این ماه در محدوده درآمد خود خرج می‌کنید.',
        de: 'Sie geben diesen Monat innerhalb Ihres Einkommens aus.',
        zh: '你本月的支出在收入范围内。',
        fr: 'Vous dépensez dans les limites de vos revenus ce mois-ci.',
        es: 'Estás gastando dentro de tus ingresos este mes.',
        tr: 'Bu ay geliriniz içinde harcama yapıyorsunuz.',
        hi: 'आप इस महीने अपनी आय के भीतर खर्च कर रहे हैं।',
      );

  String get expensesHigherThanIncome => _v(
        en: 'Your expenses are higher than your income this month.',
        ur: 'اس ماہ آپ کے اخراجات آمدنی سے زیادہ ہیں۔',
        ar: 'مصروفاتك أعلى من دخلك هذا الشهر.',
        fa: 'هزینه‌های شما این ماه بیشتر از درآمدتان است.',
        de: 'Ihre Ausgaben sind diesen Monat höher als Ihr Einkommen.',
        zh: '你本月的支出高于收入。',
        fr: 'Vos dépenses sont supérieures à vos revenus ce mois-ci.',
        es: 'Tus gastos superan tus ingresos este mes.',
        tr: 'Bu ay giderleriniz gelirinizden yüksek.',
        hi: 'इस महीने आपके खर्च आपकी आय से अधिक हैं।',
      );

  String get budget => _v(en: 'Budget', ur: 'بجٹ', ar: 'الميزانية', fa: 'بودجه', de: 'Budget', zh: '预算', fr: 'Budget', es: 'Presupuesto', tr: 'Bütçe', hi: 'बजट');
  String get analytics => _v(en: 'Analytics', ur: 'Analytics', ar: 'التحليلات', fa: 'تحلیل‌ها', de: 'Analysen', zh: '分析', fr: 'Analyses', es: 'Analíticas', tr: 'Analizler', hi: 'विश्लेषण');
  String get history => _v(en: 'History', ur: 'ہسٹری', ar: 'السجل', fa: 'تاریخچه', de: 'Verlauf', zh: '记录', fr: 'Historique', es: 'Historial', tr: 'Geçmiş', hi: 'इतिहास');
  String get currencyRates => _v(en: 'Currency Rates', ur: 'کرنسی ریٹس', ar: 'أسعار العملات', fa: 'نرخ ارز', de: 'Währungskurse', zh: '货币汇率', fr: 'Taux de change', es: 'Tipos de cambio', tr: 'Döviz Kurları', hi: 'मुद्रा दरें');
  String get savingsGoals => _v(en: 'Savings Goals', ur: 'سیونگ گولز', ar: 'أهداف الادخار', fa: 'اهداف پس‌انداز', de: 'Sparziele', zh: '储蓄目标', fr: 'Objectifs d’épargne', es: 'Metas de ahorro', tr: 'Tasarruf Hedefleri', hi: 'बचत लक्ष्य');
  String get recurringBills => _v(en: 'Recurring Bills', ur: 'بار بار آنے والے بلز', ar: 'الفواتير المتكررة', fa: 'قبض‌های تکراری', de: 'Wiederkehrende Rechnungen', zh: '周期账单', fr: 'Factures récurrentes', es: 'Facturas recurrentes', tr: 'Tekrarlayan Faturalar', hi: 'दोहराए जाने वाले बिल');
  String get addRecord => _v(en: 'Add Record', ur: 'ریکارڈ شامل کریں', ar: 'إضافة سجل', fa: 'افزودن رکورد', de: 'Eintrag hinzufügen', zh: '添加记录', fr: 'Ajouter un enregistrement', es: 'Añadir registro', tr: 'Kayıt Ekle', hi: 'रिकॉर्ड जोड़ें');
  String get incomeOrExpense => _v(en: 'Income or expense', ur: 'آمدنی یا خرچ', ar: 'دخل أو مصروف', fa: 'درآمد یا هزینه', de: 'Einnahme oder Ausgabe', zh: '收入或支出', fr: 'Revenu ou dépense', es: 'Ingreso o gasto', tr: 'Gelir veya gider', hi: 'आय या खर्च');
  String get spendingInsights => _v(en: 'Spending insights', ur: 'خرچ کی insights', ar: 'رؤى الإنفاق', fa: 'تحلیل هزینه', de: 'Ausgaben-Einblicke', zh: '支出洞察', fr: 'Aperçus des dépenses', es: 'Información de gastos', tr: 'Harcama içgörüleri', hi: 'खर्च की जानकारी');
  String get liveExchange => _v(en: 'Live exchange', ur: 'لائیو ایکسچینج', ar: 'صرف مباشر', fa: 'نرخ زنده', de: 'Live-Wechselkurs', zh: '实时汇率', fr: 'Change en direct', es: 'Cambio en vivo', tr: 'Canlı kur', hi: 'लाइव एक्सचेंज');
  String get setLimits => _v(en: 'Set limits', ur: 'حد مقرر کریں', ar: 'تعيين الحدود', fa: 'تعیین محدودیت', de: 'Limits festlegen', zh: '设置限额', fr: 'Définir des limites', es: 'Establecer límites', tr: 'Limit belirle', hi: 'सीमाएं सेट करें');
  String get trackProgress => _v(en: 'Track progress', ur: 'پیش رفت ٹریک کریں', ar: 'تتبع التقدم', fa: 'پیگیری پیشرفت', de: 'Fortschritt verfolgen', zh: '跟踪进度', fr: 'Suivre les progrès', es: 'Seguir progreso', tr: 'İlerlemeyi takip et', hi: 'प्रगति ट्रैक करें');
  String get monthlyPayments => _v(en: 'Monthly payments', ur: 'ماہانہ ادائیگیاں', ar: 'مدفوعات شهرية', fa: 'پرداخت‌های ماهانه', de: 'Monatliche Zahlungen', zh: '每月付款', fr: 'Paiements mensuels', es: 'Pagos mensuales', tr: 'Aylık ödemeler', hi: 'मासिक भुगतान');
  String get scanReceipt => _v(en: 'Scan Receipt', ur: 'رسید اسکین کریں', ar: 'مسح الإيصال', fa: 'اسکن رسید', de: 'Beleg scannen', zh: '扫描收据', fr: 'Scanner le reçu', es: 'Escanear recibo', tr: 'Fiş Tara', hi: 'रसीद स्कैन करें');
  String get receiptEntry => _v(en: 'OCR expense entry', ur: 'OCR خرچ انٹری', ar: 'إدخال مصروف OCR', fa: 'ثبت هزینه OCR', de: 'OCR-Ausgabeneintrag', zh: 'OCR支出录入', fr: 'Saisie OCR des dépenses', es: 'Entrada OCR de gasto', tr: 'OCR gider girişi', hi: 'OCR खर्च एंट्री');
  String get reports => _v(en: 'Reports', ur: 'رپورٹس', ar: 'التقارير', fa: 'گزارش‌ها', de: 'Berichte', zh: '报告', fr: 'Rapports', es: 'Informes', tr: 'Raporlar', hi: 'रिपोर्ट्स');
  String get exportPdf => _v(en: 'Export PDF', ur: 'PDF ایکسپورٹ', ar: 'تصدير PDF', fa: 'خروجی PDF', de: 'PDF exportieren', zh: '导出PDF', fr: 'Exporter PDF', es: 'Exportar PDF', tr: 'PDF dışa aktar', hi: 'PDF निर्यात');
  String get smartAiInsights => _v(en: 'Smart AI Insights', ur: 'Smart AI Insights', ar: 'رؤى الذكاء الاصطناعي', fa: 'بینش هوشمند AI', de: 'Smarte KI-Einblicke', zh: '智能AI洞察', fr: 'Aperçus IA intelligents', es: 'Ideas inteligentes de IA', tr: 'Akıllı AI İçgörüleri', hi: 'स्मार्ट AI जानकारी');
  String get quickActions => _v(en: 'Quick Actions', ur: 'فوری ایکشنز', ar: 'إجراءات سريعة', fa: 'اقدامات سریع', de: 'Schnellaktionen', zh: '快捷操作', fr: 'Actions rapides', es: 'Acciones rápidas', tr: 'Hızlı İşlemler', hi: 'त्वरित कार्य');
  String get recentActivity => _v(en: 'Recent Activity', ur: 'حالیہ سرگرمی', ar: 'النشاط الأخير', fa: 'فعالیت اخیر', de: 'Letzte Aktivität', zh: '最近活动', fr: 'Activité récente', es: 'Actividad reciente', tr: 'Son Aktivite', hi: 'हाल की गतिविधि');
  String get viewAll => _v(en: 'View All', ur: 'سب دیکھیں', ar: 'عرض الكل', fa: 'مشاهده همه', de: 'Alle anzeigen', zh: '查看全部', fr: 'Voir tout', es: 'Ver todo', tr: 'Tümünü Gör', hi: 'सभी देखें');

  String get loadingBudgetStatus => _v(en: 'Loading budget status...', ur: 'بجٹ اسٹیٹس لوڈ ہو رہا ہے...', ar: 'جارٍ تحميل حالة الميزانية...', fa: 'در حال بارگذاری وضعیت بودجه...', de: 'Budgetstatus wird geladen...', zh: '正在加载预算状态...', fr: 'Chargement du budget...', es: 'Cargando estado del presupuesto...', tr: 'Bütçe durumu yükleniyor...', hi: 'बजट स्थिति लोड हो रही है...');
  String get couldNotLoadBudget => _v(en: 'Could not load budget. Tap to open Budget screen.', ur: 'بجٹ لوڈ نہیں ہو سکا۔ Budget screen کھولنے کے لیے tap کریں۔', ar: 'تعذر تحميل الميزانية. اضغط لفتح شاشة الميزانية.', fa: 'بودجه بارگذاری نشد. برای باز کردن صفحه بودجه ضربه بزنید.', de: 'Budget konnte nicht geladen werden. Tippen Sie zum Öffnen.', zh: '无法加载预算。点击打开预算页面。', fr: 'Impossible de charger le budget. Appuyez pour ouvrir.', es: 'No se pudo cargar el presupuesto. Toca para abrir.', tr: 'Bütçe yüklenemedi. Açmak için dokunun.', hi: 'बजट लोड नहीं हुआ। बजट स्क्रीन खोलने के लिए टैप करें।');
  String get noMonthlyBudgetSet => _v(en: 'No monthly budget set', ur: 'ماہانہ بجٹ سیٹ نہیں', ar: 'لا توجد ميزانية شهرية', fa: 'بودجه ماهانه تنظیم نشده', de: 'Kein Monatsbudget festgelegt', zh: '未设置月度预算', fr: 'Aucun budget mensuel défini', es: 'Sin presupuesto mensual', tr: 'Aylık bütçe yok', hi: 'मासिक बजट सेट नहीं');
  String get tapToSetBudget => _v(en: 'Tap here to set a spending limit for this month.', ur: 'اس ماہ کی spending limit سیٹ کرنے کے لیے یہاں tap کریں۔', ar: 'اضغط هنا لتعيين حد إنفاق لهذا الشهر.', fa: 'برای تعیین محدودیت هزینه این ماه ضربه بزنید.', de: 'Tippen Sie hier, um ein Ausgabenlimit festzulegen.', zh: '点击此处设置本月支出限额。', fr: 'Appuyez ici pour définir une limite de dépenses.', es: 'Toca aquí para establecer un límite de gasto.', tr: 'Bu ay harcama limiti belirlemek için dokunun.', hi: 'इस महीने की खर्च सीमा सेट करने के लिए टैप करें।');
  String get budgetHealthy => _v(en: 'Budget is healthy', ur: 'بجٹ بہتر ہے', ar: 'الميزانية جيدة', fa: 'بودجه سالم است', de: 'Budget ist gesund', zh: '预算健康', fr: 'Budget sain', es: 'Presupuesto saludable', tr: 'Bütçe sağlıklı', hi: 'बजट अच्छा है');
  String get budgetHealthyMessage => _v(en: 'You are currently spending within your monthly budget.', ur: 'آپ اس وقت ماہانہ بجٹ کے اندر خرچ کر رہے ہیں۔', ar: 'أنت تنفق حالياً ضمن ميزانيتك الشهرية.', fa: 'در حال حاضر در محدوده بودجه ماهانه خرج می‌کنید.', de: 'Sie geben derzeit innerhalb Ihres Monatsbudgets aus.', zh: '你当前的支出在月度预算内。', fr: 'Vous dépensez actuellement dans votre budget mensuel.', es: 'Actualmente gastas dentro de tu presupuesto mensual.', tr: 'Şu anda aylık bütçeniz içinde harcıyorsunuz.', hi: 'आप अभी अपने मासिक बजट के भीतर खर्च कर रहे हैं।');
  String get budgetExceeded => _v(en: 'Budget exceeded', ur: 'بجٹ سے تجاوز', ar: 'تم تجاوز الميزانية', fa: 'بودجه رد شد', de: 'Budget überschritten', zh: '超出预算', fr: 'Budget dépassé', es: 'Presupuesto excedido', tr: 'Bütçe aşıldı', hi: 'बजट पार हो गया');
  String get budgetExceededMessage => _v(en: 'You have crossed your monthly budget limit.', ur: 'آپ ماہانہ بجٹ limit cross کر چکے ہیں۔', ar: 'لقد تجاوزت حد ميزانيتك الشهرية.', fa: 'از حد بودجه ماهانه عبور کرده‌اید.', de: 'Sie haben Ihr Monatsbudget überschritten.', zh: '你已超过月度预算限额。', fr: 'Vous avez dépassé votre limite mensuelle.', es: 'Has superado tu límite mensual.', tr: 'Aylık bütçe limitinizi aştınız.', hi: 'आपने मासिक बजट सीमा पार कर दी है।');
  String get nearBudgetLimit => _v(en: 'Near budget limit', ur: 'بجٹ limit کے قریب', ar: 'قريب من حد الميزانية', fa: 'نزدیک حد بودجه', de: 'Nahe am Budgetlimit', zh: '接近预算限额', fr: 'Proche de la limite', es: 'Cerca del límite', tr: 'Bütçe limitine yakın', hi: 'बजट सीमा के करीब');
  String get nearBudgetMessage => _v(en: 'You are close to your monthly spending limit.', ur: 'آپ ماہانہ خرچ limit کے قریب ہیں۔', ar: 'أنت قريب من حد الإنفاق الشهري.', fa: 'به حد هزینه ماهانه نزدیک هستید.', de: 'Sie sind nahe an Ihrem monatlichen Ausgabenlimit.', zh: '你接近月度支出限额。', fr: 'Vous êtes proche de votre limite mensuelle.', es: 'Estás cerca del límite mensual.', tr: 'Aylık harcama limitinize yakınsınız.', hi: 'आप मासिक खर्च सीमा के करीब हैं।');
  String get used => _v(en: 'used', ur: 'استعمال', ar: 'مستخدم', fa: 'استفاده شده', de: 'verwendet', zh: '已用', fr: 'utilisé', es: 'usado', tr: 'kullanıldı', hi: 'उपयोग');
  String get remaining => _v(en: 'remaining', ur: 'باقی', ar: 'متبقي', fa: 'باقی‌مانده', de: 'übrig', zh: '剩余', fr: 'restant', es: 'restante', tr: 'kalan', hi: 'बाकी');

  String get loadingRecurringBills => _v(en: 'Loading recurring bills...', ur: 'Recurring bills لوڈ ہو رہے ہیں...', ar: 'جارٍ تحميل الفواتير المتكررة...', fa: 'در حال بارگذاری قبض‌های تکراری...', de: 'Wiederkehrende Rechnungen werden geladen...', zh: '正在加载周期账单...', fr: 'Chargement des factures récurrentes...', es: 'Cargando facturas recurrentes...', tr: 'Tekrarlayan faturalar yükleniyor...', hi: 'Recurring bills लोड हो रहे हैं...');
  String get couldNotLoadRecurringBills => _v(en: 'Could not load recurring bills. Tap to open.', ur: 'Recurring bills لوڈ نہیں ہو سکے۔ کھولنے کے لیے tap کریں۔', ar: 'تعذر تحميل الفواتير المتكررة. اضغط للفتح.', fa: 'قبض‌های تکراری بارگذاری نشد. برای باز کردن ضربه بزنید.', de: 'Konnte nicht geladen werden. Tippen zum Öffnen.', zh: '无法加载周期账单。点击打开。', fr: 'Impossible de charger. Appuyez pour ouvrir.', es: 'No se pudo cargar. Toca para abrir.', tr: 'Yüklenemedi. Açmak için dokunun.', hi: 'लोड नहीं हुआ। खोलने के लिए टैप करें।');
  String get noRecurringBills => _v(en: 'No recurring bills', ur: 'کوئی recurring bill نہیں', ar: 'لا توجد فواتير متكررة', fa: 'قبض تکراری وجود ندارد', de: 'Keine wiederkehrenden Rechnungen', zh: '没有周期账单', fr: 'Aucune facture récurrente', es: 'Sin facturas recurrentes', tr: 'Tekrarlayan fatura yok', hi: 'कोई recurring bill नहीं');
  String get addRecurringBillsMessage => _v(en: 'Add rent, internet, subscriptions, or monthly payments.', ur: 'Rent, internet, subscriptions یا monthly payments شامل کریں۔', ar: 'أضف الإيجار أو الإنترنت أو الاشتراكات أو المدفوعات الشهرية.', fa: 'اجاره، اینترنت، اشتراک‌ها یا پرداخت‌های ماهانه را اضافه کنید.', de: 'Fügen Sie Miete, Internet, Abos oder Monatszahlungen hinzu.', zh: '添加房租、网络、订阅或每月付款。', fr: 'Ajoutez loyer, internet, abonnements ou paiements mensuels.', es: 'Añade renta, internet, suscripciones o pagos mensuales.', tr: 'Kira, internet, abonelik veya aylık ödemeler ekleyin.', hi: 'किराया, इंटरनेट, subscription या मासिक भुगतान जोड़ें।');
  String get activeRecurring => _v(en: 'active recurring', ur: 'active recurring', ar: 'متكررة نشطة', fa: 'تکراری فعال', de: 'aktive wiederkehrende', zh: '个有效周期', fr: 'récurrent actif', es: 'recurrente activa', tr: 'aktif tekrarlayan', hi: 'active recurring');
  String get bill => _v(en: 'bill', ur: 'bill', ar: 'فاتورة', fa: 'قبض', de: 'Rechnung', zh: '账单', fr: 'facture', es: 'factura', tr: 'fatura', hi: 'बिल');
  String get bills => _v(en: 'bills', ur: 'bills', ar: 'فواتير', fa: 'قبض‌ها', de: 'Rechnungen', zh: '账单', fr: 'factures', es: 'facturas', tr: 'faturalar', hi: 'बिल');
  String get monthlyFixedCost => _v(en: 'Monthly fixed cost', ur: 'ماہانہ fixed cost', ar: 'التكلفة الشهرية الثابتة', fa: 'هزینه ثابت ماهانه', de: 'Monatliche Fixkosten', zh: '每月固定成本', fr: 'Coût fixe mensuel', es: 'Costo fijo mensual', tr: 'Aylık sabit maliyet', hi: 'मासिक fixed cost');
  String get paidThisMonth => _v(en: 'paid this month', ur: 'اس ماہ paid', ar: 'مدفوع هذا الشهر', fa: 'پرداخت شده این ماه', de: 'diesen Monat bezahlt', zh: '本月已支付', fr: 'payé ce mois-ci', es: 'pagado este mes', tr: 'bu ay ödendi', hi: 'इस महीने paid');
  String get dueSoon => _v(en: 'due soon', ur: 'جلد due', ar: 'مستحق قريباً', fa: 'سررسید نزدیک', de: 'bald fällig', zh: '即将到期', fr: 'bientôt dû', es: 'vence pronto', tr: 'yakında ödenecek', hi: 'जल्द देय');

  String get aiMoneyHealth => _v(en: 'AI Money Health', ur: 'AI Money Health', ar: 'صحة المال بالذكاء الاصطناعي', fa: 'سلامت مالی AI', de: 'KI-Geldgesundheit', zh: 'AI财务健康', fr: 'Santé financière IA', es: 'Salud financiera IA', tr: 'AI Para Sağlığı', hi: 'AI Money Health');
  String get personalizedInsights => _v(en: 'Personalized insights from your monthly activity.', ur: 'آپ کی monthly activity سے personalized insights۔', ar: 'رؤى مخصصة من نشاطك الشهري.', fa: 'بینش‌های شخصی از فعالیت ماهانه شما.', de: 'Personalisierte Einblicke aus Ihrer Monatsaktivität.', zh: '来自你月度活动的个性化洞察。', fr: 'Aperçus personnalisés de votre activité mensuelle.', es: 'Información personalizada de tu actividad mensual.', tr: 'Aylık etkinliğinizden kişisel içgörüler.', hi: 'आपकी मासिक गतिविधि से व्यक्तिगत जानकारी।');
  String get generatingSmartInsights => _v(en: 'Generating smart insights...', ur: 'Smart insights بن رہی ہیں...', ar: 'جارٍ إنشاء الرؤى الذكية...', fa: 'در حال تولید بینش هوشمند...', de: 'Smarte Einblicke werden erstellt...', zh: '正在生成智能洞察...', fr: 'Génération des aperçus...', es: 'Generando ideas inteligentes...', tr: 'Akıllı içgörüler oluşturuluyor...', hi: 'Smart insights बन रही हैं...');
  String get startTracking => _v(en: 'Start tracking', ur: 'Tracking شروع کریں', ar: 'ابدأ التتبع', fa: 'شروع پیگیری', de: 'Tracking starten', zh: '开始跟踪', fr: 'Commencer le suivi', es: 'Comenzar seguimiento', tr: 'Takibe başla', hi: 'ट्रैकिंग शुरू करें');
  String get startTrackingMessage => _v(en: 'Add at least a few income and expense records so SmartSpend AI can detect your spending pattern.', ur: 'کچھ income اور expense records شامل کریں تاکہ SmartSpend AI spending pattern سمجھ سکے۔', ar: 'أضف بعض سجلات الدخل والمصروفات حتى يكتشف SmartSpend AI نمط إنفاقك.', fa: 'چند رکورد درآمد و هزینه اضافه کنید تا SmartSpend AI الگوی خرج شما را تشخیص دهد.', de: 'Fügen Sie einige Einnahmen und Ausgaben hinzu, damit SmartSpend AI Ihr Muster erkennt.', zh: '添加一些收入和支出记录，以便 SmartSpend AI 识别你的支出模式。', fr: 'Ajoutez quelques revenus et dépenses pour que SmartSpend AI détecte vos habitudes.', es: 'Añade algunos ingresos y gastos para detectar tu patrón.', tr: 'Harcama düzeninizi algılamak için birkaç gelir ve gider ekleyin.', hi: 'कुछ आय और खर्च रिकॉर्ड जोड़ें ताकि SmartSpend AI आपका spending pattern समझ सके।');
  String get createMonthlyBudget => _v(en: 'Create a monthly budget', ur: 'ماہانہ بجٹ بنائیں', ar: 'أنشئ ميزانية شهرية', fa: 'بودجه ماهانه بسازید', de: 'Monatsbudget erstellen', zh: '创建月度预算', fr: 'Créer un budget mensuel', es: 'Crear presupuesto mensual', tr: 'Aylık bütçe oluştur', hi: 'मासिक बजट बनाएं');
  String get createMonthlyBudgetMessage => _v(en: 'A budget gives the app a limit to compare your spending against and makes insights more useful.', ur: 'Budget app کو spending compare کرنے کی limit دیتا ہے اور insights کو بہتر بناتا ہے۔', ar: 'تمنح الميزانية التطبيق حداً لمقارنة إنفاقك وتجعل الرؤى أكثر فائدة.', fa: 'بودجه حدی برای مقایسه هزینه‌ها فراهم می‌کند و بینش‌ها را مفیدتر می‌سازد.', de: 'Ein Budget gibt der App ein Limit und macht Einblicke nützlicher.', zh: '预算为应用提供比较支出的限额，让洞察更有用。', fr: 'Un budget donne une limite et rend les aperçus plus utiles.', es: 'Un presupuesto da un límite y hace más útiles las ideas.', tr: 'Bütçe uygulamaya karşılaştırma limiti verir ve içgörüleri faydalı yapar.', hi: 'बजट app को खर्च compare करने की limit देता है।');
  String get smartTipOfMonth => _v(en: 'Smart tip of the month', ur: 'اس ماہ کی smart tip', ar: 'نصيحة ذكية للشهر', fa: 'نکته هوشمند ماه', de: 'Smart-Tipp des Monats', zh: '本月智能提示', fr: 'Conseil intelligent du mois', es: 'Consejo inteligente del mes', tr: 'Ayın akıllı ipucu', hi: 'महीने की smart tip');
  String get smartTipMessage => _v(en: 'Record small daily expenses too. Small purchases often explain why monthly balance drops.', ur: 'چھوٹے daily expenses بھی record کریں۔ چھوٹی purchases اکثر balance کم ہونے کی وجہ ہوتی ہیں۔', ar: 'سجل المصروفات اليومية الصغيرة أيضاً. المشتريات الصغيرة تفسر انخفاض الرصيد.', fa: 'هزینه‌های کوچک روزانه را هم ثبت کنید. خریدهای کوچک علت افت مانده هستند.', de: 'Erfassen Sie auch kleine tägliche Ausgaben. Kleine Käufe erklären oft sinkende Salden.', zh: '也记录小额日常支出。小购买常解释余额下降。', fr: 'Notez aussi les petites dépenses quotidiennes. Elles expliquent souvent la baisse du solde.', es: 'Registra también pequeños gastos diarios. A menudo explican la caída del saldo.', tr: 'Küçük günlük giderleri de kaydedin. Küçük harcamalar bakiyeyi düşürür.', hi: 'छोटे daily expenses भी रिकॉर्ड करें। छोटी purchases balance कम करती हैं।');

  String get aiBudgetExceededMessage => _v(en: 'You have crossed your monthly budget. Pause non-essential spending and review recent transactions.', ur: 'آپ monthly budget cross کر چکے ہیں۔ غیر ضروری spending روکیں اور recent transactions دیکھیں۔', ar: 'لقد تجاوزت ميزانيتك الشهرية. أوقف الإنفاق غير الضروري وراجع المعاملات.', fa: 'از بودجه ماهانه عبور کرده‌اید. هزینه‌های غیرضروری را متوقف کنید.', de: 'Sie haben Ihr Monatsbudget überschritten. Stoppen Sie unnötige Ausgaben.', zh: '你已超出月度预算。暂停非必要支出并检查交易。', fr: 'Vous avez dépassé votre budget. Réduisez les dépenses non essentielles.', es: 'Has superado tu presupuesto. Pausa gastos no esenciales.', tr: 'Aylık bütçeyi aştınız. Gereksiz harcamaları durdurun.', hi: 'आपने मासिक बजट पार कर दिया है। गैर जरूरी खर्च रोकें।');
  String get youHaveUsed => _v(en: 'You have used', ur: 'آپ استعمال کر چکے ہیں', ar: 'لقد استخدمت', fa: 'شما استفاده کرده‌اید', de: 'Sie haben verwendet', zh: '你已使用', fr: 'Vous avez utilisé', es: 'Has usado', tr: 'Kullandınız', hi: 'आप उपयोग कर चुके हैं');
  String get ofYourBudgetSlowSpending => _v(en: 'of your budget. Try to slow spending for the rest of the month.', ur: 'اپنے budget کا۔ باقی ماہ spending کم کریں۔', ar: 'من ميزانيتك. حاول تقليل الإنفاق لبقية الشهر.', fa: 'از بودجه خود. برای باقی ماه هزینه را کاهش دهید.', de: 'Ihres Budgets. Reduzieren Sie den Rest des Monats die Ausgaben.', zh: '的预算。尝试减少本月剩余时间的支出。', fr: 'de votre budget. Essayez de ralentir les dépenses.', es: 'de tu presupuesto. Intenta reducir el gasto.', tr: 'bütçenizden. Ayın kalanı için harcamayı azaltın.', hi: 'अपने बजट का। बाकी महीने खर्च कम करें।');
  String get budgetLooksHealthy => budgetHealthy;
  String get youAreStillWithinBudget => _v(en: 'You are still within your budget with', ur: 'آپ ابھی budget کے اندر ہیں، باقی', ar: 'ما زلت ضمن ميزانيتك مع', fa: 'هنوز در بودجه هستید با', de: 'Sie liegen noch im Budget mit', zh: '你仍在预算内，剩余', fr: 'Vous êtes encore dans le budget avec', es: 'Aún estás dentro del presupuesto con', tr: 'Hâlâ bütçeniz içindesiniz:', hi: 'आप अभी बजट के अंदर हैं, बाकी');
  String get budgetMissing => _v(en: 'Budget missing', ur: 'Budget missing', ar: 'الميزانية غير موجودة', fa: 'بودجه وجود ندارد', de: 'Budget fehlt', zh: '缺少预算', fr: 'Budget manquant', es: 'Falta presupuesto', tr: 'Bütçe eksik', hi: 'बजट missing');
  String get budgetMissingMessage => _v(en: 'Set a monthly budget so SmartSpend AI can warn you before spending gets too high.', ur: 'Monthly budget سیٹ کریں تاکہ SmartSpend AI زیادہ spending سے پہلے warn کر سکے۔', ar: 'ضع ميزانية شهرية ليحذرك التطبيق قبل ارتفاع الإنفاق.', fa: 'بودجه ماهانه تنظیم کنید تا برنامه قبل از افزایش هزینه هشدار دهد.', de: 'Legen Sie ein Monatsbudget fest, damit die App Sie warnt.', zh: '设置月度预算，以便应用在支出过高前提醒你。', fr: 'Définissez un budget pour être alerté avant trop de dépenses.', es: 'Establece un presupuesto para recibir alertas.', tr: 'Harcamalar artmadan uyarı için bütçe belirleyin.', hi: 'Monthly budget सेट करें ताकि app high spending से पहले warn करे।');
  String get expensesAboveIncome => _v(en: 'Expenses are above income', ur: 'Expenses income سے زیادہ ہیں', ar: 'المصروفات أعلى من الدخل', fa: 'هزینه‌ها بیشتر از درآمد است', de: 'Ausgaben über Einkommen', zh: '支出高于收入', fr: 'Dépenses supérieures aux revenus', es: 'Gastos por encima de ingresos', tr: 'Giderler gelirden fazla', hi: 'खर्च आय से अधिक हैं');
  String get expensesAboveIncomeMessage => _v(en: 'Your monthly spending is higher than your income. Focus on reducing the biggest category first.', ur: 'Monthly spending income سے زیادہ ہے۔ پہلے biggest category کم کریں۔', ar: 'إنفاقك الشهري أعلى من دخلك. ركز على أكبر فئة أولاً.', fa: 'هزینه ماهانه از درآمد بیشتر است. ابتدا بزرگ‌ترین دسته را کاهش دهید.', de: 'Ihre Ausgaben sind höher als Ihr Einkommen. Reduzieren Sie zuerst die größte Kategorie.', zh: '月支出高于收入。先减少最大类别。', fr: 'Vos dépenses dépassent vos revenus. Réduisez d’abord la plus grande catégorie.', es: 'Tus gastos superan ingresos. Reduce primero la categoría mayor.', tr: 'Aylık gider gelirden yüksek. Önce en büyük kategoriyi azaltın.', hi: 'Monthly spending income से ज्यादा है। पहले बड़ी category कम करें।');
  String get highSpendingRatio => _v(en: 'High spending ratio', ur: 'High spending ratio', ar: 'نسبة إنفاق عالية', fa: 'نسبت هزینه بالا', de: 'Hohe Ausgabenquote', zh: '高支出比例', fr: 'Ratio de dépenses élevé', es: 'Alta proporción de gasto', tr: 'Yüksek harcama oranı', hi: 'High spending ratio');
  String get ofYourIncomeKeepBelow => _v(en: 'of your income this month. Try keeping it below 70%.', ur: 'اپنی income کا اس ماہ۔ اسے 70% سے کم رکھنے کی کوشش کریں۔', ar: 'من دخلك هذا الشهر. حاول إبقاءها أقل من 70%.', fa: 'از درآمد این ماه. سعی کنید زیر 70٪ نگه دارید.', de: 'Ihres Einkommens. Versuchen Sie unter 70% zu bleiben.', zh: '的本月收入。尽量保持在70%以下。', fr: 'de vos revenus. Essayez de rester sous 70%.', es: 'de tus ingresos. Intenta mantenerlo bajo 70%.', tr: 'gelirinizin. %70 altında tutmaya çalışın.', hi: 'अपनी income का। इसे 70% से कम रखें।');
  String get strongSavingPosition => _v(en: 'Strong saving position', ur: 'Strong saving position', ar: 'وضع ادخار قوي', fa: 'وضعیت پس‌انداز قوی', de: 'Starke Sparposition', zh: '强储蓄状态', fr: 'Bonne position d’épargne', es: 'Buena posición de ahorro', tr: 'Güçlü tasarruf durumu', hi: 'Strong saving position');
  String get strongSavingMessage => _v(en: 'Your expenses are below half of your income. This is a healthy month for saving.', ur: 'Expenses income کے half سے کم ہیں۔ Saving کے لیے healthy month ہے۔', ar: 'مصروفاتك أقل من نصف دخلك. هذا شهر جيد للادخار.', fa: 'هزینه‌ها کمتر از نصف درآمد است. ماه خوبی برای پس‌انداز است.', de: 'Ihre Ausgaben liegen unter der Hälfte Ihres Einkommens.', zh: '支出低于收入一半。本月适合储蓄。', fr: 'Vos dépenses sont sous la moitié des revenus. Bon mois pour épargner.', es: 'Tus gastos están por debajo de la mitad de ingresos.', tr: 'Giderler gelirinizin yarısından az. Tasarruf için iyi ay.', hi: 'Expenses income के half से कम हैं। Saving के लिए अच्छा महीना है।');
  String get spendingControlled => _v(en: 'Spending is controlled', ur: 'Spending controlled ہے', ar: 'الإنفاق تحت السيطرة', fa: 'هزینه کنترل شده است', de: 'Ausgaben unter Kontrolle', zh: '支出受控', fr: 'Dépenses contrôlées', es: 'Gasto controlado', tr: 'Harcama kontrol altında', hi: 'Spending controlled है');
  String get yourExpensesAreAbout => _v(en: 'Your expenses are about', ur: 'آپ کے expenses تقریباً', ar: 'مصروفاتك حوالي', fa: 'هزینه‌های شما حدود', de: 'Ihre Ausgaben betragen etwa', zh: '你的支出约为', fr: 'Vos dépenses représentent environ', es: 'Tus gastos son aproximadamente', tr: 'Giderleriniz yaklaşık', hi: 'आपके expenses लगभग');
  String get ofIncomeMonitorCategory => _v(en: 'of income. Keep monitoring your top category.', ur: 'income کے ہیں۔ Top category monitor کرتے رہیں۔', ar: 'من الدخل. استمر بمراقبة أكبر فئة.', fa: 'از درآمد است. دسته اصلی را پیگیری کنید.', de: 'des Einkommens. Beobachten Sie Ihre Top-Kategorie.', zh: '收入。继续关注最大类别。', fr: 'des revenus. Surveillez votre catégorie principale.', es: 'de ingresos. Vigila tu categoría principal.', tr: 'gelirin. En büyük kategoriyi izleyin.', hi: 'income के हैं। Top category monitor करें।');
  String get incomeNotRecorded => _v(en: 'Income not recorded', ur: 'Income record نہیں', ar: 'الدخل غير مسجل', fa: 'درآمد ثبت نشده', de: 'Einkommen nicht erfasst', zh: '未记录收入', fr: 'Revenu non enregistré', es: 'Ingreso no registrado', tr: 'Gelir kaydedilmedi', hi: 'Income record नहीं');
  String get incomeNotRecordedMessage => _v(en: 'You have expenses but no income record this month. Add income to make balance insights accurate.', ur: 'Expenses ہیں لیکن income record نہیں۔ Accurate balance کے لیے income add کریں۔', ar: 'لديك مصروفات دون دخل مسجل. أضف الدخل لدقة الرصيد.', fa: 'هزینه دارید اما درآمد ثبت نشده. برای دقت مانده درآمد اضافه کنید.', de: 'Sie haben Ausgaben, aber kein Einkommen. Fügen Sie Einkommen hinzu.', zh: '你有支出但未记录收入。添加收入以提高准确性。', fr: 'Vous avez des dépenses mais aucun revenu. Ajoutez le revenu.', es: 'Tienes gastos pero no ingresos. Añade ingresos.', tr: 'Gider var ama gelir yok. Doğru bakiye için gelir ekleyin.', hi: 'Expenses हैं लेकिन income record नहीं। Balance accurate करने के लिए income add करें।');
  String get topCategory => _v(en: 'Top category', ur: 'Top category', ar: 'أعلى فئة', fa: 'دسته برتر', de: 'Top-Kategorie', zh: '最高类别', fr: 'Catégorie principale', es: 'Categoría principal', tr: 'En yüksek kategori', hi: 'Top category');
  String get spentHere => _v(en: 'spent here', ur: 'یہاں خرچ ہوا', ar: 'أُنفقت هنا', fa: 'اینجا خرج شده', de: 'hier ausgegeben', zh: '花在这里', fr: 'dépensé ici', es: 'gastado aquí', tr: 'burada harcandı', hi: 'यहां खर्च हुआ');
  String get about => _v(en: 'about', ur: 'تقریباً', ar: 'حوالي', fa: 'حدود', de: 'etwa', zh: '约', fr: 'environ', es: 'aprox.', tr: 'yaklaşık', hi: 'लगभग');
  String get ofMonthlyExpenses => _v(en: 'of monthly expenses', ur: 'monthly expenses کا', ar: 'من المصروفات الشهرية', fa: 'از هزینه‌های ماهانه', de: 'der Monatsausgaben', zh: '月支出', fr: 'des dépenses mensuelles', es: 'de gastos mensuales', tr: 'aylık giderlerin', hi: 'monthly expenses का');
  String get possibleSavingAmount => _v(en: 'Possible saving amount', ur: 'Possible saving amount', ar: 'مبلغ ادخار محتمل', fa: 'مبلغ پس‌انداز ممکن', de: 'Möglicher Sparbetrag', zh: '可能储蓄金额', fr: 'Montant d’épargne possible', es: 'Ahorro posible', tr: 'Olası tasarruf miktarı', hi: 'Possible saving amount');
  String get youCurrentlyHave => _v(en: 'You currently have', ur: 'آپ کے پاس currently', ar: 'لديك حالياً', fa: 'در حال حاضر دارید', de: 'Sie haben derzeit', zh: '你目前有', fr: 'Vous avez actuellement', es: 'Actualmente tienes', tr: 'Şu anda var', hi: 'आपके पास currently');
  String get leftConsiderSaving => _v(en: 'left. Consider moving part of it into savings.', ur: 'باقی ہے۔ اس کا کچھ حصہ savings میں رکھیں۔', ar: 'متبقي. فكر في تحويل جزء منه للادخار.', fa: 'باقی مانده. بخشی را پس‌انداز کنید.', de: 'übrig. Legen Sie einen Teil davon zurück.', zh: '剩余。考虑存一部分。', fr: 'restant. Envisagez d’en épargner une partie.', es: 'restante. Considera ahorrar una parte.', tr: 'kaldı. Bir kısmını tasarrufa ayırın.', hi: 'बाकी है। कुछ हिस्सा savings में रखें।');
  String get severalExpenseEntriesTip => _v(en: 'You have several expense entries this month. Group small purchases by category to find hidden spending habits.', ur: 'اس ماہ کئی expenses ہیں۔ Hidden spending habits کے لیے small purchases category wise دیکھیں۔', ar: 'لديك عدة مصروفات هذا الشهر. صنف المشتريات الصغيرة لاكتشاف العادات.', fa: 'چند هزینه این ماه دارید. خریدهای کوچک را دسته‌بندی کنید.', de: 'Sie haben mehrere Ausgaben. Gruppieren Sie kleine Käufe nach Kategorie.', zh: '本月有多条支出。按类别分组小额购买以发现习惯。', fr: 'Vous avez plusieurs dépenses. Groupez les petits achats par catégorie.', es: 'Tienes varios gastos. Agrupa compras pequeñas por categoría.', tr: 'Bu ay birçok gider var. Küçük alışverişleri kategoriye göre gruplayın.', hi: 'इस महीने कई खर्च हैं। Hidden habits के लिए छोटी purchases category wise देखें।');
  String get addExpensesRegularlyTip => _v(en: 'Add expenses regularly instead of at month-end. Fresh records make insights more accurate.', ur: 'Month-end کے بجائے expenses regularly add کریں۔ Fresh records insights accurate بناتے ہیں۔', ar: 'أضف المصروفات بانتظام بدلاً من نهاية الشهر.', fa: 'هزینه‌ها را منظم ثبت کنید نه پایان ماه.', de: 'Erfassen Sie Ausgaben regelmäßig statt am Monatsende.', zh: '定期添加支出而不是月底一次性添加。', fr: 'Ajoutez les dépenses régulièrement, pas en fin de mois.', es: 'Añade gastos regularmente, no al final del mes.', tr: 'Giderleri ay sonunda değil düzenli ekleyin.', hi: 'Month-end के बजाय expenses regularly add करें।');

  String get savedRate => _v(en: 'Saved rate', ur: 'Saved rate', ar: 'السعر المحفوظ', fa: 'نرخ ذخیره‌شده', de: 'Gespeicherter Kurs', zh: '保存汇率', fr: 'Taux enregistré', es: 'Tasa guardada', tr: 'Kayıtlı kur', hi: 'Saved rate');
  String get original => _v(en: 'Original', ur: 'Original', ar: 'الأصلي', fa: 'اصلی', de: 'Original', zh: '原始', fr: 'Original', es: 'Original', tr: 'Orijinal', hi: 'Original');
  String get noRecordsYet => _v(en: 'No records yet', ur: 'ابھی کوئی record نہیں', ar: 'لا توجد سجلات بعد', fa: 'هنوز رکوردی نیست', de: 'Noch keine Einträge', zh: '暂无记录', fr: 'Aucun enregistrement', es: 'Aún no hay registros', tr: 'Henüz kayıt yok', hi: 'अभी कोई रिकॉर्ड नहीं');
  String get addFirstRecordMessage => _v(en: 'Add your first income or expense and your recent activity will appear here.', ur: 'اپنی پہلی income یا expense add کریں، recent activity یہاں آئے گی۔', ar: 'أضف أول دخل أو مصروف وسيظهر النشاط هنا.', fa: 'اولین درآمد یا هزینه را اضافه کنید تا فعالیت اینجا نمایش داده شود.', de: 'Fügen Sie den ersten Eintrag hinzu; er erscheint hier.', zh: '添加第一条收入或支出，最近活动将显示在这里。', fr: 'Ajoutez votre premier revenu ou dépense; il apparaîtra ici.', es: 'Añade tu primer ingreso o gasto y aparecerá aquí.', tr: 'İlk gelir veya gideri ekleyin, burada görünsün.', hi: 'पहली income या expense add करें, recent activity यहां दिखेगी।');
  String get loadingRecentActivity => _v(en: 'Loading recent activity...', ur: 'Recent activity لوڈ ہو رہی ہے...', ar: 'جارٍ تحميل النشاط الأخير...', fa: 'در حال بارگذاری فعالیت اخیر...', de: 'Letzte Aktivität wird geladen...', zh: '正在加载最近活动...', fr: 'Chargement de l’activité récente...', es: 'Cargando actividad reciente...', tr: 'Son aktivite yükleniyor...', hi: 'Recent activity लोड हो रही है...');
  String get couldNotLoadMonthlySummary => _v(en: 'Could not load monthly summary. Pull down to refresh.', ur: 'Monthly summary لوڈ نہیں ہو سکی۔ Refresh کے لیے pull down کریں۔', ar: 'تعذر تحميل الملخص الشهري. اسحب للتحديث.', fa: 'خلاصه ماهانه بارگذاری نشد. برای تازه‌سازی بکشید.', de: 'Monatsübersicht konnte nicht geladen werden. Zum Aktualisieren ziehen.', zh: '无法加载月度摘要。下拉刷新。', fr: 'Impossible de charger le résumé mensuel. Tirez pour actualiser.', es: 'No se pudo cargar el resumen mensual. Desliza para actualizar.', tr: 'Aylık özet yüklenemedi. Yenilemek için aşağı çekin.', hi: 'Monthly summary लोड नहीं हुई। Refresh के लिए pull down करें।');

  String scoreMessage(int score) {
    if (score >= 80) {
      return _v(
        en: 'Excellent money health. Your spending pattern looks controlled this month.',
        ur: 'Excellent money health۔ اس ماہ spending pattern controlled لگ رہا ہے۔',
        ar: 'صحة مالية ممتازة. يبدو نمط إنفاقك منظماً هذا الشهر.',
        fa: 'سلامت مالی عالی است. الگوی هزینه شما کنترل‌شده است.',
        de: 'Ausgezeichnete Geldgesundheit. Ihr Ausgabenmuster wirkt kontrolliert.',
        zh: '财务健康优秀。本月支出模式受控。',
        fr: 'Excellente santé financière. Vos dépenses semblent maîtrisées.',
        es: 'Excelente salud financiera. Tu gasto parece controlado.',
        tr: 'Mükemmel para sağlığı. Harcama düzeniniz kontrollü.',
        hi: 'Excellent money health। इस महीने spending controlled लग रही है।',
      );
    }

    if (score >= 65) {
      return _v(
        en: 'Good money health. A few small improvements can make this month stronger.',
        ur: 'Good money health۔ کچھ improvements اس ماہ کو بہتر بنا سکتی ہیں۔',
        ar: 'صحة مالية جيدة. بعض التحسينات الصغيرة ستجعل الشهر أقوى.',
        fa: 'سلامت مالی خوب است. چند بهبود کوچک ماه را بهتر می‌کند.',
        de: 'Gute Geldgesundheit. Kleine Verbesserungen stärken den Monat.',
        zh: '财务健康良好。小改进可让本月更稳。',
        fr: 'Bonne santé financière. Quelques améliorations peuvent aider.',
        es: 'Buena salud financiera. Pequeñas mejoras ayudarán.',
        tr: 'İyi para sağlığı. Küçük iyileştirmeler ayı güçlendirir.',
        hi: 'Good money health। छोटी improvements इस महीने को बेहतर बना सकती हैं।',
      );
    }

    if (score >= 45) {
      return _v(
        en: 'Moderate money health. Review budget and top categories carefully.',
        ur: 'Moderate money health۔ Budget اور top categories کو carefully review کریں۔',
        ar: 'صحة مالية متوسطة. راجع الميزانية وأهم الفئات بعناية.',
        fa: 'سلامت مالی متوسط است. بودجه و دسته‌های اصلی را بررسی کنید.',
        de: 'Mittlere Geldgesundheit. Prüfen Sie Budget und Top-Kategorien.',
        zh: '财务健康中等。仔细检查预算和主要类别。',
        fr: 'Santé financière moyenne. Vérifiez budget et catégories.',
        es: 'Salud financiera moderada. Revisa presupuesto y categorías.',
        tr: 'Orta para sağlığı. Bütçe ve kategorileri inceleyin.',
        hi: 'Moderate money health। Budget और top categories review करें।',
      );
    }

    return _v(
      en: 'Your money health needs attention. Focus on reducing expenses and tracking income.',
      ur: 'Money health کو attention چاہیے۔ Expenses کم کریں اور income track کریں۔',
      ar: 'صحتك المالية تحتاج انتباهاً. ركز على تقليل المصروفات وتتبع الدخل.',
      fa: 'سلامت مالی نیاز به توجه دارد. هزینه‌ها را کاهش دهید و درآمد را پیگیری کنید.',
      de: 'Ihre Geldgesundheit braucht Aufmerksamkeit. Reduzieren Sie Ausgaben.',
      zh: '财务健康需要关注。专注减少支出并跟踪收入。',
      fr: 'Votre santé financière nécessite de l’attention. Réduisez les dépenses.',
      es: 'Tu salud financiera necesita atención. Reduce gastos y registra ingresos.',
      tr: 'Para sağlığınız dikkat istiyor. Giderleri azaltıp geliri izleyin.',
      hi: 'Money health को attention चाहिए। Expenses कम करें और income track करें।',
    );
  }

  String categoryAdvice(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return _v(en: 'Try setting a weekly food limit.', ur: 'Weekly food limit set کریں۔', ar: 'حاول تحديد حد أسبوعي للطعام.', fa: 'برای غذا حد هفتگی تعیین کنید.', de: 'Setzen Sie ein wöchentliches Essenslimit.', zh: '尝试设置每周餐饮限额。', fr: 'Fixez une limite alimentaire hebdomadaire.', es: 'Establece un límite semanal para comida.', tr: 'Haftalık yemek limiti belirleyin.', hi: 'Weekly food limit set करें।');
      case 'transport':
        return _v(en: 'Check if fuel, taxi, or travel costs can be reduced.', ur: 'Fuel, taxi یا travel cost کم ہو سکتی ہے یا نہیں دیکھیں۔', ar: 'تحقق من إمكانية تقليل الوقود أو التاكسي.', fa: 'بررسی کنید هزینه سوخت یا سفر کم می‌شود یا نه.', de: 'Prüfen Sie, ob Transportkosten sinken können.', zh: '检查燃油、出租车或出行费用是否可减少。', fr: 'Vérifiez si les coûts de transport peuvent baisser.', es: 'Revisa si puedes reducir transporte.', tr: 'Ulaşım maliyetleri azalabilir mi kontrol edin.', hi: 'Fuel, taxi या travel cost कम करें।');
      case 'shopping':
        return _v(en: 'Use a 24-hour wait rule before non-essential purchases.', ur: 'Non-essential purchases سے پہلے 24-hour wait rule استعمال کریں۔', ar: 'استخدم قاعدة الانتظار 24 ساعة قبل الشراء غير الضروري.', fa: 'قبل خرید غیرضروری 24 ساعت صبر کنید.', de: 'Nutzen Sie die 24-Stunden-Regel.', zh: '非必要购买前等待24小时。', fr: 'Attendez 24 h avant un achat non essentiel.', es: 'Usa regla de espera de 24 horas.', tr: 'Gereksiz alışveriş için 24 saat bekleyin.', hi: 'Non-essential purchases से पहले 24-hour wait rule अपनाएं।');
      case 'bills':
        return _v(en: 'Review subscriptions and recurring payments.', ur: 'Subscriptions اور recurring payments review کریں۔', ar: 'راجع الاشتراكات والمدفوعات المتكررة.', fa: 'اشتراک‌ها و پرداخت‌های تکراری را بررسی کنید.', de: 'Prüfen Sie Abos und wiederkehrende Zahlungen.', zh: '检查订阅和周期付款。', fr: 'Vérifiez abonnements et paiements récurrents.', es: 'Revisa suscripciones y pagos recurrentes.', tr: 'Abonelikleri ve tekrar eden ödemeleri kontrol edin.', hi: 'Subscriptions और recurring payments review करें।');
      default:
        return _v(en: 'Review this category to see if any expense can be reduced.', ur: 'اس category کو review کریں کہ expense کم ہو سکتا ہے یا نہیں۔', ar: 'راجع هذه الفئة لمعرفة ما يمكن تقليله.', fa: 'این دسته را بررسی کنید تا هزینه کاهش یابد.', de: 'Prüfen Sie diese Kategorie auf Einsparungen.', zh: '检查此类别是否可减少支出。', fr: 'Vérifiez cette catégorie pour réduire les dépenses.', es: 'Revisa esta categoría para reducir gastos.', tr: 'Bu kategoride azaltılabilecek gider var mı bakın.', hi: 'इस category को review करें।');
    }
  }
}