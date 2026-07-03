import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../budget/providers/budget_providers.dart';
import '../../expenses/data/expense_model.dart';
import '../../expenses/providers/expense_providers.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(currentMonthExpensesProvider);
    final displaySummaryAsync = ref.watch(displayMonthSummaryProvider);
    final baseSummary = ref.watch(currentMonthSummaryProvider);
    final budgetStatus = ref.watch(budgetStatusProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _AnalyticsTexts(languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.analytics),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentMonthExpensesProvider);
            ref.invalidate(displayMonthSummaryProvider);
            ref.invalidate(currentMonthBudgetProvider);
            ref.invalidate(budgetStatusProvider);

            await Future.delayed(const Duration(milliseconds: 300));
          },
          child: displaySummaryAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, _) => _AnalyticsErrorState(
              message: error.toString(),
              t: t,
            ),
            data: (summary) {
              return expensesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => _AnalyticsErrorState(
                  message: error.toString(),
                  t: t,
                ),
                data: (records) {
                  final conversionRate = _calculateDisplayConversionRate(
                    baseSummary: baseSummary,
                    displaySummary: summary,
                  );

                  final categoryTotals = _buildCategoryTotals(
                    records: records,
                    conversionRate: conversionRate,
                  );

                  final topCategories = categoryTotals.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));

                  final dailyExpenseTrend = _buildDailyExpenseTrend(
                    records: records,
                    conversionRate: conversionRate,
                  );

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 860,
                          ),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 650),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _AnalyticsHeaderCard(
                                  income: summary.income,
                                  expense: summary.expense,
                                  balance: summary.balance,
                                  currency: summary.currency,
                                  t: t,
                                ),

                                const SizedBox(height: 16),

                                _IncomeExpenseComparisonCard(
                                  income: summary.income,
                                  expense: summary.expense,
                                  currency: summary.currency,
                                  t: t,
                                ),

                                const SizedBox(height: 16),

                                _MonthlyForecastCard(
                                  income: summary.income,
                                  expense: summary.expense,
                                  budgetStatus: budgetStatus,
                                  records: records,
                                  currency: summary.currency,
                                  t: t,
                                ),

                                const SizedBox(height: 16),

                                _DailySpendingLineChartCard(
                                  points: dailyExpenseTrend,
                                  currency: summary.currency,
                                  t: t,
                                ),

                                const SizedBox(height: 16),

                                _SmartAnalyticsInsightCard(
                                  income: summary.income,
                                  expense: summary.expense,
                                  balance: summary.balance,
                                  recordsCount: records.length,
                                  topCategories: topCategories,
                                  t: t,
                                ),

                                const SizedBox(height: 16),

                                if (records.isEmpty)
                                  _NoAnalyticsDataCard(t: t)
                                else ...[
                                  _CategoryBreakdownCard(
                                    categoryTotals: topCategories,
                                    currency: summary.currency,
                                    t: t,
                                  ),

                                  const SizedBox(height: 16),

                                  _RecordStatsCard(
                                    records: records,
                                    conversionRate: conversionRate,
                                    currency: summary.currency,
                                    t: t,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  double _calculateDisplayConversionRate({
    required MonthlyExpenseSummary baseSummary,
    required MonthlyExpenseSummary displaySummary,
  }) {
    if (baseSummary.expense > 0) {
      return displaySummary.expense / baseSummary.expense;
    }

    if (baseSummary.income > 0) {
      return displaySummary.income / baseSummary.income;
    }

    return 1;
  }

  Map<String, double> _buildCategoryTotals({
    required List<ExpenseModel> records,
    required double conversionRate,
  }) {
    final Map<String, double> totals = {};

    for (final record in records) {
      if (record.type != ExpenseType.expense) continue;

      final displayAmount = record.convertedAmount * conversionRate;

      totals[record.category] = (totals[record.category] ?? 0) + displayAmount;
    }

    return totals;
  }

  List<_DailyExpensePoint> _buildDailyExpenseTrend({
    required List<ExpenseModel> records,
    required double conversionRate,
  }) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);

    final totals = List<double>.filled(daysInMonth, 0);

    for (final record in records) {
      if (record.type != ExpenseType.expense) continue;

      final day = record.date.day;

      if (day < 1 || day > daysInMonth) continue;

      totals[day - 1] += record.convertedAmount * conversionRate;
    }

    return List.generate(
      daysInMonth,
      (index) {
        return _DailyExpensePoint(
          day: index + 1,
          amount: totals[index],
        );
      },
    );
  }
}

class _AnalyticsHeaderCard extends StatelessWidget {
  final double income;
  final double expense;
  final double balance;
  final String currency;
  final _AnalyticsTexts t;

  const _AnalyticsHeaderCard({
    required this.income,
    required this.expense,
    required this.balance,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isPositive = balance >= 0;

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
            color: colorScheme.primary.withOpacity(0.24),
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
                      Icons.analytics_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      t.analytics,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                t.thisMonth,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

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

              const SizedBox(height: 18),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isPositive
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isPositive
                          ? t.positiveBalance
                          : t.spendingHigherThanIncome,
                      style: const TextStyle(
                        color: Colors.white,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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

class _IncomeExpenseComparisonCard extends StatelessWidget {
  final double income;
  final double expense;
  final String currency;
  final _AnalyticsTexts t;

  const _IncomeExpenseComparisonCard({
    required this.income,
    required this.expense,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = [income, expense, 1].reduce(
      (a, b) => a > b ? a : b,
    );

    final incomeRatio = (income / maxValue).clamp(0.0, 1.0);
    final expenseRatio = (expense / maxValue).clamp(0.0, 1.0);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.incomeVsExpenses,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            t.incomeExpenseSubtitle,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          _ProgressStatBar(
            title: t.income,
            amount: CurrencyFormatter.format(
              income,
              symbol: currency,
            ),
            ratio: incomeRatio,
            color: const Color(0xFF16A34A),
          ),

          const SizedBox(height: 18),

          _ProgressStatBar(
            title: t.expenses,
            amount: CurrencyFormatter.format(
              expense,
              symbol: currency,
            ),
            ratio: expenseRatio,
            color: const Color(0xFFEF4444),
          ),
        ],
      ),
    );
  }
}

class _MonthlyForecastCard extends StatelessWidget {
  final double income;
  final double expense;
  final BudgetStatus budgetStatus;
  final List<ExpenseModel> records;
  final String currency;
  final _AnalyticsTexts t;

  const _MonthlyForecastCard({
    required this.income,
    required this.expense,
    required this.budgetStatus,
    required this.records,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final forecast = _buildForecast();
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: forecast.color.withOpacity(0.12),
                child: Icon(
                  forecast.icon,
                  color: forecast.color,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.monthlySpendingForecast,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.forecastSubtitle,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: colorScheme.onSurfaceVariant,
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
                  color: forecast.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  forecast.statusLabel,
                  style: TextStyle(
                    color: forecast.color,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          if (forecast.noData)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withOpacity(0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.query_stats_rounded,
                    size: 42,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.noForecastYet,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    t.noForecastMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.4,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _ForecastMiniStat(
                    title: t.projectedSpend,
                    value: CurrencyFormatter.format(
                      forecast.projectedExpense,
                      symbol: currency,
                    ),
                    icon: Icons.query_stats_rounded,
                    color: forecast.color,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _ForecastMiniStat(
                    title: t.dailyAverage,
                    value: CurrencyFormatter.format(
                      forecast.dailyAverage,
                      symbol: currency,
                    ),
                    icon: Icons.today_rounded,
                    color: const Color(0xFF2563EB),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _ForecastMiniStat(
                    title: t.forecastBalance,
                    value: CurrencyFormatter.format(
                      forecast.projectedBalance,
                      symbol: currency,
                    ),
                    icon: forecast.projectedBalance >= 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    color: forecast.projectedBalance >= 0
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFEF4444),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _ForecastMiniStat(
                    title: t.safeDailySpend,
                    value: forecast.safeDailySpend == null
                        ? t.noBudget
                        : CurrencyFormatter.format(
                            forecast.safeDailySpend!,
                            symbol: currency,
                          ),
                    icon: Icons.shield_outlined,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _ForecastProgressBar(
              forecast: forecast,
              t: t,
            ),

            const SizedBox(height: 12),

            Text(
              forecast.message,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  _ForecastResult _buildForecast() {
    final expenseRecords = records.where(
      (record) => record.type == ExpenseType.expense,
    );

    if (expense <= 0 || expenseRecords.isEmpty) {
      return _ForecastResult(
        noData: true,
        projectedExpense: 0,
        projectedBalance: 0,
        dailyAverage: 0,
        safeDailySpend: null,
        progressRatio: 0,
        statusLabel: t.waiting,
        message: t.forecastWaitingMessage,
        icon: Icons.query_stats_rounded,
        color: const Color(0xFF2563EB),
      );
    }

    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    final elapsedDays = now.day <= 0 ? 1 : now.day;
    final daysRemainingRaw = daysInMonth - now.day;
    final daysRemaining = daysRemainingRaw <= 0 ? 1 : daysRemainingRaw;

    final dailyAverage = expense / elapsedDays;
    final projectedExpense = dailyAverage * daysInMonth;
    final projectedBalance = income - projectedExpense;

    double? safeDailySpend;
    double progressRatio = 0;
    String statusLabel = t.good;
    String message = t.forecastUnderControl;
    IconData icon = Icons.check_circle_rounded;
    Color color = const Color(0xFF16A34A);

    if (budgetStatus.hasBudget && budgetStatus.limit > 0) {
      final remainingBudget = budgetStatus.limit - expense;
      safeDailySpend = remainingBudget <= 0 ? 0 : remainingBudget / daysRemaining;
      progressRatio = (projectedExpense / budgetStatus.limit).clamp(0.0, 1.35);

      if (projectedExpense > budgetStatus.limit) {
        statusLabel = t.risk;
        icon = Icons.warning_rounded;
        color = const Color(0xFFEF4444);
        message = t.forecastBudgetRisk(
          CurrencyFormatter.format(
            projectedExpense - budgetStatus.limit,
            symbol: currency,
          ),
        );
      } else if (projectedExpense >= budgetStatus.limit * 0.9) {
        statusLabel = t.close;
        icon = Icons.warning_amber_rounded;
        color = const Color(0xFFF59E0B);
        message = t.forecastBudgetClose(
          CurrencyFormatter.format(
            safeDailySpend,
            symbol: currency,
          ),
        );
      } else {
        statusLabel = t.safe;
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF16A34A);
        message = t.forecastBudgetSafe(
          CurrencyFormatter.format(
            safeDailySpend,
            symbol: currency,
          ),
        );
      }
    } else if (income > 0) {
      progressRatio = (projectedExpense / income).clamp(0.0, 1.35);

      if (projectedExpense > income) {
        statusLabel = t.risk;
        icon = Icons.warning_rounded;
        color = const Color(0xFFEF4444);
        message = t.forecastIncomeRisk(
          CurrencyFormatter.format(
            projectedExpense - income,
            symbol: currency,
          ),
        );
      } else if (projectedExpense >= income * 0.8) {
        statusLabel = t.close;
        icon = Icons.warning_amber_rounded;
        color = const Color(0xFFF59E0B);
        message = t.forecastIncomeClose;
      } else {
        statusLabel = t.safe;
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF16A34A);
        message = t.forecastIncomeSafe;
      }
    } else {
      statusLabel = t.track;
      icon = Icons.info_outline_rounded;
      color = const Color(0xFF2563EB);
      progressRatio = 0.55;
      message = t.forecastNoIncome;
    }

    return _ForecastResult(
      noData: false,
      projectedExpense: projectedExpense,
      projectedBalance: projectedBalance,
      dailyAverage: dailyAverage,
      safeDailySpend: safeDailySpend,
      progressRatio: progressRatio,
      statusLabel: statusLabel,
      message: message,
      icon: icon,
      color: color,
    );
  }
}

class _ForecastMiniStat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _ForecastMiniStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 22,
          ),

          const SizedBox(height: 10),

          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class _ForecastProgressBar extends StatelessWidget {
  final _ForecastResult forecast;
  final _AnalyticsTexts t;

  const _ForecastProgressBar({
    required this.forecast,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final displayRatio = forecast.progressRatio.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.forecastProgress,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              '${(forecast.progressRatio * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                color: forecast.color,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: forecast.color.withOpacity(0.12),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: displayRatio,
              child: Container(
                color: forecast.color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ForecastResult {
  final bool noData;
  final double projectedExpense;
  final double projectedBalance;
  final double dailyAverage;
  final double? safeDailySpend;
  final double progressRatio;
  final String statusLabel;
  final String message;
  final IconData icon;
  final Color color;

  const _ForecastResult({
    required this.noData,
    required this.projectedExpense,
    required this.projectedBalance,
    required this.dailyAverage,
    required this.safeDailySpend,
    required this.progressRatio,
    required this.statusLabel,
    required this.message,
    required this.icon,
    required this.color,
  });
}

class _DailySpendingLineChartCard extends StatelessWidget {
  final List<_DailyExpensePoint> points;
  final String currency;
  final _AnalyticsTexts t;

  const _DailySpendingLineChartCard({
    required this.points,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = points.any((point) => point.amount > 0);

    final highestDay = hasData
        ? points.reduce(
            (a, b) => a.amount >= b.amount ? a : b,
          )
        : null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.dailySpendingTrend,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            t.dailyTrendSubtitle,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          if (!hasData)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withOpacity(0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.show_chart_rounded,
                    size: 42,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.noExpenseTrendYet,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.noExpenseTrendMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _DailyExpenseLineChartPainter(
                  points: points,
                  lineColor: Theme.of(context).colorScheme.primary,
                  gridColor: Theme.of(context)
                      .colorScheme
                      .outlineVariant
                      .withOpacity(0.85),
                  labelColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  dayLabel: t.day,
                ),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Icon(
                  Icons.trending_up_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    t.highestSpendingDay(
                      highestDay!.day,
                      CurrencyFormatter.format(
                        highestDay.amount,
                        symbol: currency,
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  final List<MapEntry<String, double>> categoryTotals;
  final String currency;
  final _AnalyticsTexts t;

  const _CategoryBreakdownCard({
    required this.categoryTotals,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final totalExpense = categoryTotals.fold<double>(
      0,
      (sum, item) => sum + item.value,
    );

    final topItems = categoryTotals.take(6).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.topSpendingCategories,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            t.topCategoriesSubtitle,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          if (topItems.isEmpty)
            Text(
              t.noExpenseCategoriesYet,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            ...List.generate(topItems.length, (index) {
              final item = topItems[index];
              final ratio = totalExpense <= 0 ? 0.0 : item.value / totalExpense;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == topItems.length - 1 ? 0 : 16,
                ),
                child: _CategoryBar(
                  category: t.categoryName(item.key),
                  amount: item.value,
                  ratio: ratio,
                  currency: currency,
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SmartAnalyticsInsightCard extends StatelessWidget {
  final double income;
  final double expense;
  final double balance;
  final int recordsCount;
  final List<MapEntry<String, double>> topCategories;
  final _AnalyticsTexts t;

  const _SmartAnalyticsInsightCard({
    required this.income,
    required this.expense,
    required this.balance,
    required this.recordsCount,
    required this.topCategories,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final insight = _buildInsight();

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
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
                  t.smartInsight,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  insight,
                  style: TextStyle(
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

  String _buildInsight() {
    if (recordsCount == 0) {
      return t.addRecordsForInsights;
    }

    if (income > 0 && expense / income >= 0.9) {
      return t.spentAlmostAllIncome;
    }

    if (income > 0 && expense / income >= 0.7) {
      return t.expensesAboveSeventy;
    }

    if (topCategories.isNotEmpty) {
      final top = topCategories.first;
      return t.highestCategoryInsight(t.categoryName(top.key));
    }

    if (balance > 0) {
      return t.goodPositiveBalance;
    }

    return t.trackMoreRecords;
  }
}

class _RecordStatsCard extends StatelessWidget {
  final List<ExpenseModel> records;
  final double conversionRate;
  final String currency;
  final _AnalyticsTexts t;

  const _RecordStatsCard({
    required this.records,
    required this.conversionRate,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final incomeCount = records
        .where((item) => item.type == ExpenseType.income)
        .length;

    final expenseCount = records
        .where((item) => item.type == ExpenseType.expense)
        .length;

    final averageExpense = _calculateAverageExpense(records);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.monthlyRecordStats,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 16),

          _StatRow(
            label: t.totalRecords,
            value: records.length.toString(),
            icon: Icons.receipt_long_rounded,
          ),

          const SizedBox(height: 12),

          _StatRow(
            label: t.incomeRecords,
            value: incomeCount.toString(),
            icon: Icons.arrow_downward_rounded,
          ),

          const SizedBox(height: 12),

          _StatRow(
            label: t.expenseRecords,
            value: expenseCount.toString(),
            icon: Icons.arrow_upward_rounded,
          ),

          const SizedBox(height: 12),

          _StatRow(
            label: t.averageExpense,
            value: CurrencyFormatter.format(
              averageExpense,
              symbol: currency,
            ),
            icon: Icons.equalizer_rounded,
          ),
        ],
      ),
    );
  }

  double _calculateAverageExpense(List<ExpenseModel> records) {
    final expenses = records
        .where((item) => item.type == ExpenseType.expense)
        .map((item) => item.convertedAmount * conversionRate)
        .toList();

    if (expenses.isEmpty) return 0;

    final total = expenses.fold<double>(
      0,
      (sum, item) => sum + item,
    );

    return total / expenses.length;
  }
}

class _ProgressStatBar extends StatelessWidget {
  final String title;
  final String amount;
  final double ratio;
  final Color color;

  const _ProgressStatBar({
    required this.title,
    required this.amount,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final safeRatio = ratio.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              amount,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: color.withOpacity(0.12),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: safeRatio,
              child: Container(
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final String category;
  final double amount;
  final double ratio;
  final String currency;

  const _CategoryBar({
    required this.category,
    required this.amount,
    required this.ratio,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final safeRatio = ratio.clamp(0.0, 1.0);
    final percentage = (safeRatio * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                category,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '$percentage%',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 9,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: safeRatio,
              child: Container(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),

        const SizedBox(height: 5),

        Text(
          CurrencyFormatter.format(
            amount,
            symbol: currency,
          ),
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor:
              Theme.of(context).colorScheme.primary.withOpacity(0.10),
          child: Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),

        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _DailyExpensePoint {
  final int day;
  final double amount;

  const _DailyExpensePoint({
    required this.day,
    required this.amount,
  });
}

class _DailyExpenseLineChartPainter extends CustomPainter {
  final List<_DailyExpensePoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final String dayLabel;

  const _DailyExpenseLineChartPainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.dayLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final chartRect = Rect.fromLTWH(
      48,
      18,
      size.width - 64,
      size.height - 52,
    );

    final maxAmount = points
        .map((point) => point.amount)
        .reduce((a, b) => a > b ? a : b);

    if (maxAmount <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    final axisPaint = Paint()
      ..color = labelColor.withOpacity(0.55)
      ..strokeWidth = 1;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = lineColor.withOpacity(0.10)
      ..style = PaintingStyle.fill;

    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i <= 4; i++) {
      final y = chartRect.top + (chartRect.height / 4) * i;

      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );

      final value = maxAmount - ((maxAmount / 4) * i);

      _drawText(
        canvas: canvas,
        text: _formatCompactNumber(value),
        offset: Offset(0, y - 8),
        color: labelColor,
        fontSize: 10,
        maxWidth: 42,
      );
    }

    canvas.drawLine(
      Offset(chartRect.left, chartRect.bottom),
      Offset(chartRect.right, chartRect.bottom),
      axisPaint,
    );

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final point = points[i];

      final x = points.length == 1
          ? chartRect.left
          : chartRect.left + (chartRect.width * i / (points.length - 1));

      final y = chartRect.bottom -
          ((point.amount / maxAmount).clamp(0.0, 1.0) * chartRect.height);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, chartRect.bottom);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(chartRect.right, chartRect.bottom);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    for (int i = 0; i < points.length; i++) {
      final point = points[i];

      if (point.amount <= 0) continue;

      final x = points.length == 1
          ? chartRect.left
          : chartRect.left + (chartRect.width * i / (points.length - 1));

      final y = chartRect.bottom -
          ((point.amount / maxAmount).clamp(0.0, 1.0) * chartRect.height);

      canvas.drawCircle(
        Offset(x, y),
        4,
        dotPaint,
      );
    }

    final firstDay = points.first.day;
    final middleDay = points[(points.length / 2).floor()].day;
    final lastDay = points.last.day;

    _drawText(
      canvas: canvas,
      text: '$dayLabel $firstDay',
      offset: Offset(chartRect.left - 8, chartRect.bottom + 12),
      color: labelColor,
      fontSize: 10,
      maxWidth: 50,
    );

    _drawText(
      canvas: canvas,
      text: '$dayLabel $middleDay',
      offset: Offset(chartRect.center.dx - 25, chartRect.bottom + 12),
      color: labelColor,
      fontSize: 10,
      maxWidth: 60,
    );

    _drawText(
      canvas: canvas,
      text: '$dayLabel $lastDay',
      offset: Offset(chartRect.right - 40, chartRect.bottom + 12),
      color: labelColor,
      fontSize: 10,
      maxWidth: 60,
    );
  }

  void _drawText({
    required Canvas canvas,
    required String text,
    required Offset offset,
    required Color color,
    required double fontSize,
    required double maxWidth,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );

    textPainter.layout(
      minWidth: 0,
      maxWidth: maxWidth,
    );

    textPainter.paint(canvas, offset);
  }

  String _formatCompactNumber(double value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }

    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }

    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }

    return value.toStringAsFixed(0);
  }

  @override
  bool shouldRepaint(covariant _DailyExpenseLineChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelColor != labelColor ||
        oldDelegate.dayLabel != dayLabel;
  }
}

class _NoAnalyticsDataCard extends StatelessWidget {
  final _AnalyticsTexts t;

  const _NoAnalyticsDataCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 52,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            t.noAnalyticsYet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.noAnalyticsMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsErrorState extends StatelessWidget {
  final String message;
  final _AnalyticsTexts t;

  const _AnalyticsErrorState({
    required this.message,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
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
                t.analyticsFailed,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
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
      ],
    );
  }
}

class _AnalyticsTexts {
  final String code;

  const _AnalyticsTexts(this.code);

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

  String get analytics => _v(
        en: 'Analytics',
        ur: 'Analytics',
        ar: 'التحليلات',
        fa: 'تحلیل‌ها',
        de: 'Analysen',
        zh: '分析',
        fr: 'Analyses',
        es: 'Analíticas',
        tr: 'Analizler',
        hi: 'विश्लेषण',
      );

  String get thisMonth => _v(
        en: 'This Month',
        ur: 'اس ماہ',
        ar: 'هذا الشهر',
        fa: 'این ماه',
        de: 'Diesen Monat',
        zh: '本月',
        fr: 'Ce mois-ci',
        es: 'Este mes',
        tr: 'Bu Ay',
        hi: 'इस महीने',
      );

  String get positiveBalance => _v(
        en: 'You have a positive balance this month.',
        ur: 'اس ماہ آپ کا balance positive ہے۔',
        ar: 'لديك رصيد إيجابي هذا الشهر.',
        fa: 'این ماه مانده شما مثبت است.',
        de: 'Sie haben diesen Monat einen positiven Saldo.',
        zh: '你本月余额为正。',
        fr: 'Votre solde est positif ce mois-ci.',
        es: 'Tienes un saldo positivo este mes.',
        tr: 'Bu ay bakiyeniz pozitif.',
        hi: 'इस महीने आपका balance positive है।',
      );

  String get spendingHigherThanIncome => _v(
        en: 'Your spending is higher than your income this month.',
        ur: 'اس ماہ آپ کا خرچ income سے زیادہ ہے۔',
        ar: 'إنفاقك أعلى من دخلك هذا الشهر.',
        fa: 'هزینه شما این ماه بیشتر از درآمدتان است.',
        de: 'Ihre Ausgaben sind diesen Monat höher als Ihr Einkommen.',
        zh: '你本月支出高于收入。',
        fr: 'Vos dépenses dépassent vos revenus ce mois-ci.',
        es: 'Tus gastos superan tus ingresos este mes.',
        tr: 'Bu ay harcamanız gelirinizden yüksek.',
        hi: 'इस महीने आपका खर्च income से ज्यादा है।',
      );

  String get incomeVsExpenses => _v(
        en: 'Income vs Expenses',
        ur: 'آمدنی بمقابلہ اخراجات',
        ar: 'الدخل مقابل المصروفات',
        fa: 'درآمد در برابر هزینه‌ها',
        de: 'Einnahmen vs. Ausgaben',
        zh: '收入与支出',
        fr: 'Revenus vs dépenses',
        es: 'Ingresos vs gastos',
        tr: 'Gelir ve Giderler',
        hi: 'आय बनाम खर्च',
      );

  String get incomeExpenseSubtitle => _v(
        en: 'A quick comparison of money coming in and going out.',
        ur: 'آنے اور جانے والے پیسوں کا فوری comparison۔',
        ar: 'مقارنة سريعة بين الأموال الداخلة والخارجة.',
        fa: 'مقایسه سریع پول ورودی و خروجی.',
        de: 'Ein schneller Vergleich von Geldzufluss und -abfluss.',
        zh: '快速比较进账和支出。',
        fr: 'Comparaison rapide de l’argent entrant et sortant.',
        es: 'Comparación rápida del dinero que entra y sale.',
        tr: 'Giren ve çıkan paranın hızlı karşılaştırması.',
        hi: 'आने और जाने वाले पैसों की quick comparison।',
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

  String get monthlySpendingForecast => _v(
        en: 'Monthly Spending Forecast',
        ur: 'ماہانہ spending forecast',
        ar: 'توقعات الإنفاق الشهرية',
        fa: 'پیش‌بینی هزینه ماهانه',
        de: 'Monatliche Ausgabenprognose',
        zh: '月度支出预测',
        fr: 'Prévision des dépenses mensuelles',
        es: 'Pronóstico mensual de gastos',
        tr: 'Aylık Harcama Tahmini',
        hi: 'मासिक spending forecast',
      );

  String get forecastSubtitle => _v(
        en: 'Estimated month-end result based on current spending pace.',
        ur: 'Current spending pace کی بنیاد پر month-end estimate۔',
        ar: 'نتيجة نهاية الشهر المقدرة بناءً على وتيرة الإنفاق الحالية.',
        fa: 'نتیجه تخمینی پایان ماه بر اساس سرعت فعلی هزینه.',
        de: 'Geschätztes Monatsende basierend auf aktuellem Ausgabentempo.',
        zh: '基于当前支出速度估算月末结果。',
        fr: 'Résultat de fin de mois estimé selon le rythme actuel.',
        es: 'Resultado estimado de fin de mes según el ritmo actual.',
        tr: 'Mevcut harcama hızına göre ay sonu tahmini.',
        hi: 'Current spending pace के आधार पर month-end estimate।',
      );

  String get noForecastYet => _v(
        en: 'No forecast yet',
        ur: 'ابھی forecast نہیں',
        ar: 'لا توجد توقعات بعد',
        fa: 'هنوز پیش‌بینی وجود ندارد',
        de: 'Noch keine Prognose',
        zh: '暂无预测',
        fr: 'Aucune prévision',
        es: 'Sin pronóstico aún',
        tr: 'Henüz tahmin yok',
        hi: 'अभी forecast नहीं',
      );

  String get noForecastMessage => _v(
        en: 'Add expense records this month to predict expected month-end spending.',
        ur: 'Month-end spending predict کرنے کے لیے اس ماہ expense records add کریں۔',
        ar: 'أضف سجلات المصروفات هذا الشهر لتوقع إنفاق نهاية الشهر.',
        fa: 'برای پیش‌بینی هزینه پایان ماه، رکوردهای هزینه اضافه کنید.',
        de: 'Fügen Sie Ausgaben hinzu, um Monatsende-Ausgaben zu prognostizieren.',
        zh: '添加本月支出记录以预测月末支出。',
        fr: 'Ajoutez des dépenses pour prévoir les dépenses de fin de mois.',
        es: 'Añade gastos para predecir el gasto de fin de mes.',
        tr: 'Ay sonu harcamasını tahmin etmek için gider ekleyin.',
        hi: 'Month-end spending predict करने के लिए expense records add करें।',
      );

  String get projectedSpend => _v(en: 'Projected Spend', ur: 'Projected Spend', ar: 'الإنفاق المتوقع', fa: 'هزینه پیش‌بینی‌شده', de: 'Prognostizierte Ausgaben', zh: '预计支出', fr: 'Dépenses prévues', es: 'Gasto proyectado', tr: 'Tahmini Harcama', hi: 'Projected Spend');
  String get dailyAverage => _v(en: 'Daily Average', ur: 'Daily Average', ar: 'المتوسط اليومي', fa: 'میانگین روزانه', de: 'Tagesdurchschnitt', zh: '日均', fr: 'Moyenne quotidienne', es: 'Promedio diario', tr: 'Günlük Ortalama', hi: 'Daily Average');
  String get forecastBalance => _v(en: 'Forecast Balance', ur: 'Forecast Balance', ar: 'الرصيد المتوقع', fa: 'مانده پیش‌بینی‌شده', de: 'Prognose-Saldo', zh: '预测余额', fr: 'Solde prévu', es: 'Saldo proyectado', tr: 'Tahmini Bakiye', hi: 'Forecast Balance');
  String get safeDailySpend => _v(en: 'Safe Daily Spend', ur: 'Safe Daily Spend', ar: 'الإنفاق اليومي الآمن', fa: 'هزینه روزانه امن', de: 'Sicherer Tagesbetrag', zh: '安全日支出', fr: 'Dépense quotidienne sûre', es: 'Gasto diario seguro', tr: 'Güvenli Günlük Harcama', hi: 'Safe Daily Spend');
  String get noBudget => _v(en: 'No budget', ur: 'No budget', ar: 'لا توجد ميزانية', fa: 'بدون بودجه', de: 'Kein Budget', zh: '无预算', fr: 'Aucun budget', es: 'Sin presupuesto', tr: 'Bütçe yok', hi: 'No budget');
  String get forecastProgress => _v(en: 'Forecast progress', ur: 'Forecast progress', ar: 'تقدم التوقعات', fa: 'پیشرفت پیش‌بینی', de: 'Prognosefortschritt', zh: '预测进度', fr: 'Progression prévue', es: 'Progreso del pronóstico', tr: 'Tahmin ilerlemesi', hi: 'Forecast progress');

  String get waiting => _v(en: 'Waiting', ur: 'Waiting', ar: 'انتظار', fa: 'در انتظار', de: 'Warten', zh: '等待中', fr: 'En attente', es: 'Esperando', tr: 'Bekliyor', hi: 'Waiting');
  String get good => _v(en: 'Good', ur: 'Good', ar: 'جيد', fa: 'خوب', de: 'Gut', zh: '良好', fr: 'Bon', es: 'Bueno', tr: 'İyi', hi: 'Good');
  String get risk => _v(en: 'Risk', ur: 'Risk', ar: 'خطر', fa: 'ریسک', de: 'Risiko', zh: '风险', fr: 'Risque', es: 'Riesgo', tr: 'Risk', hi: 'Risk');
  String get close => _v(en: 'Close', ur: 'Close', ar: 'قريب', fa: 'نزدیک', de: 'Knapp', zh: '接近', fr: 'Proche', es: 'Cerca', tr: 'Yakın', hi: 'Close');
  String get safe => _v(en: 'Safe', ur: 'Safe', ar: 'آمن', fa: 'امن', de: 'Sicher', zh: '安全', fr: 'Sûr', es: 'Seguro', tr: 'Güvenli', hi: 'Safe');
  String get track => _v(en: 'Track', ur: 'Track', ar: 'تتبع', fa: 'پیگیری', de: 'Verfolgen', zh: '跟踪', fr: 'Suivre', es: 'Seguir', tr: 'Takip', hi: 'Track');

  String get forecastWaitingMessage => _v(
        en: 'Add expense records this month to generate a spending forecast.',
        ur: 'Spending forecast کے لیے اس ماہ expense records add کریں۔',
        ar: 'أضف سجلات مصروفات هذا الشهر لإنشاء توقعات الإنفاق.',
        fa: 'برای ایجاد پیش‌بینی هزینه، رکوردهای هزینه اضافه کنید.',
        de: 'Fügen Sie Ausgaben hinzu, um eine Prognose zu erstellen.',
        zh: '添加本月支出记录以生成支出预测。',
        fr: 'Ajoutez des dépenses pour générer une prévision.',
        es: 'Añade gastos para generar un pronóstico.',
        tr: 'Harcama tahmini için gider kayıtları ekleyin.',
        hi: 'Spending forecast के लिए expense records add करें।',
      );

  String get forecastUnderControl => _v(
        en: 'At your current pace, your projected month-end spending is under control.',
        ur: 'Current pace پر projected month-end spending control میں ہے۔',
        ar: 'وفق وتيرتك الحالية، إنفاق نهاية الشهر المتوقع تحت السيطرة.',
        fa: 'با روند فعلی، هزینه پایان ماه تحت کنترل است.',
        de: 'Bei aktuellem Tempo sind die Monatsausgaben unter Kontrolle.',
        zh: '按当前速度，预计月末支出可控。',
        fr: 'À ce rythme, les dépenses prévues sont maîtrisées.',
        es: 'Al ritmo actual, el gasto proyectado está controlado.',
        tr: 'Mevcut hızda ay sonu harcamanız kontrol altında.',
        hi: 'Current pace पर projected month-end spending control में है।',
      );

  String forecastBudgetRisk(String amount) => _v(
        en: 'Forecast warning: you may exceed your monthly budget by $amount if spending continues at this pace.',
        ur: 'Forecast warning: اگر spending اسی pace پر رہی تو budget $amount سے exceed ہو سکتا ہے۔',
        ar: 'تحذير: قد تتجاوز ميزانيتك الشهرية بمقدار $amount إذا استمر الإنفاق بهذا المعدل.',
        fa: 'هشدار: اگر هزینه با این روند ادامه یابد، بودجه شما به اندازه $amount رد می‌شود.',
        de: 'Warnung: Sie könnten Ihr Monatsbudget um $amount überschreiten.',
        zh: '预测警告：若继续当前支出速度，可能超出预算 $amount。',
        fr: 'Attention : vous pourriez dépasser le budget de $amount.',
        es: 'Advertencia: podrías exceder el presupuesto por $amount.',
        tr: 'Uyarı: Bu hızla bütçeyi $amount aşabilirsiniz.',
        hi: 'Forecast warning: इसी pace पर budget $amount से exceed हो सकता है।',
      );

  String forecastBudgetClose(String amount) => _v(
        en: 'You are likely to finish close to your budget limit. Keep daily spending below $amount for the rest of the month.',
        ur: 'آپ budget limit کے قریب finish کر سکتے ہیں۔ باقی ماہ daily spending $amount سے کم رکھیں۔',
        ar: 'من المحتمل أن تنهي قريباً من حد الميزانية. أبقِ الإنفاق اليومي أقل من $amount.',
        fa: 'احتمالاً نزدیک حد بودجه تمام می‌کنید. هزینه روزانه را زیر $amount نگه دارید.',
        de: 'Sie enden wohl nahe am Budgetlimit. Halten Sie tägliche Ausgaben unter $amount.',
        zh: '你可能接近预算上限。剩余时间每日支出保持低于 $amount。',
        fr: 'Vous finirez probablement proche du budget. Gardez les dépenses sous $amount par jour.',
        es: 'Probablemente termines cerca del presupuesto. Mantén el gasto diario bajo $amount.',
        tr: 'Bütçe limitine yakın bitebilir. Günlük harcamayı $amount altında tutun.',
        hi: 'आप budget limit के करीब finish कर सकते हैं। Daily spending $amount से कम रखें।',
      );

  String forecastBudgetSafe(String amount) => _v(
        en: 'Forecast looks safe. You can spend around $amount per day and stay within budget.',
        ur: 'Forecast safe لگ رہا ہے۔ آپ روزانہ تقریباً $amount خرچ کر کے budget میں رہ سکتے ہیں۔',
        ar: 'التوقع آمن. يمكنك إنفاق حوالي $amount يومياً والبقاء ضمن الميزانية.',
        fa: 'پیش‌بینی امن است. می‌توانید روزانه حدود $amount خرج کنید.',
        de: 'Prognose sieht sicher aus. Sie können ca. $amount pro Tag ausgeben.',
        zh: '预测安全。你每天可花约 $amount 并保持在预算内。',
        fr: 'Prévision sûre. Vous pouvez dépenser environ $amount par jour.',
        es: 'Pronóstico seguro. Puedes gastar alrededor de $amount al día.',
        tr: 'Tahmin güvenli. Günlük yaklaşık $amount harcayabilirsiniz.',
        hi: 'Forecast safe है। आप रोज लगभग $amount खर्च कर सकते हैं।',
      );

  String forecastIncomeRisk(String amount) => _v(
        en: 'Forecast warning: projected expenses may exceed your income by $amount this month.',
        ur: 'Forecast warning: projected expenses اس ماہ income سے $amount زیادہ ہو سکتے ہیں۔',
        ar: 'تحذير: قد تتجاوز المصروفات المتوقعة دخلك بمقدار $amount.',
        fa: 'هشدار: هزینه‌های پیش‌بینی‌شده ممکن است $amount از درآمد بیشتر شود.',
        de: 'Warnung: Ausgaben könnten Einkommen um $amount überschreiten.',
        zh: '预测警告：预计支出可能超过收入 $amount。',
        fr: 'Attention : les dépenses prévues peuvent dépasser vos revenus de $amount.',
        es: 'Advertencia: los gastos pueden superar ingresos por $amount.',
        tr: 'Uyarı: Giderler geliri $amount aşabilir.',
        hi: 'Forecast warning: expenses income से $amount ज्यादा हो सकते हैं।',
      );

  String get forecastIncomeClose => _v(
        en: 'You are projected to use more than 80% of income. Reduce non-essential spending to keep a healthier balance.',
        ur: 'آپ income کا 80% سے زیادہ use کر سکتے ہیں۔ Non-essential spending کم کریں۔',
        ar: 'من المتوقع أن تستخدم أكثر من 80% من الدخل. قلل الإنفاق غير الضروري.',
        fa: 'احتمالاً بیش از 80٪ درآمد خرج می‌شود. هزینه غیرضروری را کاهش دهید.',
        de: 'Sie nutzen voraussichtlich über 80% des Einkommens. Reduzieren Sie unnötige Ausgaben.',
        zh: '预计将使用超过80%的收入。减少非必要支出。',
        fr: 'Vous devriez utiliser plus de 80 % des revenus. Réduisez les dépenses non essentielles.',
        es: 'Se proyecta usar más del 80% de ingresos. Reduce gastos no esenciales.',
        tr: 'Gelirin %80’den fazlası kullanılabilir. Gereksiz harcamaları azaltın.',
        hi: 'आप income का 80% से ज्यादा use कर सकते हैं। Non-essential spending कम करें।',
      );

  String get forecastIncomeSafe => _v(
        en: 'Forecast looks healthy. Your projected spending is below your monthly income.',
        ur: 'Forecast healthy ہے۔ Projected spending monthly income سے کم ہے۔',
        ar: 'التوقع صحي. إنفاقك المتوقع أقل من دخلك الشهري.',
        fa: 'پیش‌بینی سالم است. هزینه پیش‌بینی‌شده کمتر از درآمد ماهانه است.',
        de: 'Prognose gesund. Ausgaben liegen unter dem Einkommen.',
        zh: '预测健康。预计支出低于月收入。',
        fr: 'Prévision saine. Les dépenses prévues sont sous les revenus.',
        es: 'Pronóstico saludable. El gasto está por debajo de ingresos.',
        tr: 'Tahmin sağlıklı. Harcama gelirden düşük.',
        hi: 'Forecast healthy है। Spending income से कम है।',
      );

  String get forecastNoIncome => _v(
        en: 'Expenses are being tracked, but no income is recorded. Add income to calculate a more accurate month-end forecast.',
        ur: 'Expenses track ہو رہے ہیں لیکن income record نہیں۔ Accurate forecast کے لیے income add کریں۔',
        ar: 'يتم تتبع المصروفات، لكن لا يوجد دخل مسجل. أضف الدخل لتوقع أدق.',
        fa: 'هزینه‌ها ثبت شده‌اند اما درآمدی نیست. برای پیش‌بینی دقیق‌تر درآمد اضافه کنید.',
        de: 'Ausgaben werden erfasst, aber kein Einkommen. Fügen Sie Einkommen hinzu.',
        zh: '正在跟踪支出，但未记录收入。添加收入以获得更准确预测。',
        fr: 'Les dépenses sont suivies mais aucun revenu n’est enregistré.',
        es: 'Se registran gastos pero no ingresos. Añade ingresos.',
        tr: 'Giderler izleniyor ama gelir yok. Daha doğru tahmin için gelir ekleyin.',
        hi: 'Expenses track हो रहे हैं लेकिन income record नहीं। Accurate forecast के लिए income add करें।',
      );

  String get dailySpendingTrend => _v(en: 'Daily Spending Trend', ur: 'Daily Spending Trend', ar: 'اتجاه الإنفاق اليومي', fa: 'روند هزینه روزانه', de: 'Täglicher Ausgabentrend', zh: '每日支出趋势', fr: 'Tendance quotidienne', es: 'Tendencia diaria', tr: 'Günlük Harcama Trendi', hi: 'Daily Spending Trend');
  String get dailyTrendSubtitle => _v(en: 'Track how your expenses move day by day this month.', ur: 'اس ماہ daily expenses movement track کریں۔', ar: 'تتبع حركة مصروفاتك يوماً بعد يوم هذا الشهر.', fa: 'حرکت هزینه‌ها را روزانه دنبال کنید.', de: 'Verfolgen Sie tägliche Ausgabenbewegungen.', zh: '跟踪本月每日支出变化。', fr: 'Suivez vos dépenses jour par jour ce mois-ci.', es: 'Sigue cómo se mueven tus gastos día a día.', tr: 'Bu ay harcamalarınızı gün gün izleyin.', hi: 'इस महीने daily expenses movement track करें।');
  String get noExpenseTrendYet => _v(en: 'No expense trend yet', ur: 'ابھی expense trend نہیں', ar: 'لا يوجد اتجاه مصروفات بعد', fa: 'هنوز روند هزینه نیست', de: 'Noch kein Ausgabentrend', zh: '暂无支出趋势', fr: 'Aucune tendance de dépenses', es: 'Sin tendencia de gastos', tr: 'Henüz gider trendi yok', hi: 'अभी expense trend नहीं');
  String get noExpenseTrendMessage => _v(en: 'Add expenses to see your daily spending line chart.', ur: 'Daily spending line chart دیکھنے کے لیے expenses add کریں۔', ar: 'أضف مصروفات لرؤية مخطط الإنفاق اليومي.', fa: 'برای دیدن نمودار روزانه، هزینه اضافه کنید.', de: 'Fügen Sie Ausgaben hinzu, um das Liniendiagramm zu sehen.', zh: '添加支出以查看每日支出折线图。', fr: 'Ajoutez des dépenses pour voir le graphique.', es: 'Añade gastos para ver el gráfico diario.', tr: 'Günlük çizgi grafiği için gider ekleyin.', hi: 'Daily line chart देखने के लिए expenses add करें।');
  String get day => _v(en: 'Day', ur: 'دن', ar: 'اليوم', fa: 'روز', de: 'Tag', zh: '日', fr: 'Jour', es: 'Día', tr: 'Gün', hi: 'दिन');

  String highestSpendingDay(int day, String amount) => _v(
        en: 'Highest spending day: Day $day • $amount',
        ur: 'سب سے زیادہ خرچ والا دن: دن $day • $amount',
        ar: 'أعلى يوم إنفاق: اليوم $day • $amount',
        fa: 'بیشترین روز هزینه: روز $day • $amount',
        de: 'Höchster Ausgabentag: Tag $day • $amount',
        zh: '最高支出日：第 $day 天 • $amount',
        fr: 'Jour de dépense le plus élevé : Jour $day • $amount',
        es: 'Día de mayor gasto: Día $day • $amount',
        tr: 'En yüksek harcama günü: Gün $day • $amount',
        hi: 'सबसे ज्यादा खर्च वाला दिन: दिन $day • $amount',
      );

  String get topSpendingCategories => _v(en: 'Top Spending Categories', ur: 'Top Spending Categories', ar: 'أعلى فئات الإنفاق', fa: 'دسته‌های اصلی هزینه', de: 'Top-Ausgabenkategorien', zh: '最高支出类别', fr: 'Principales catégories', es: 'Principales categorías', tr: 'En Çok Harcama Kategorileri', hi: 'Top Spending Categories');
  String get topCategoriesSubtitle => _v(en: 'See where most of your money is going.', ur: 'دیکھیں زیادہ پیسے کہاں جا رہے ہیں۔', ar: 'اعرف أين يذهب معظم مالك.', fa: 'ببینید بیشتر پول شما کجا می‌رود.', de: 'Sehen Sie, wohin das meiste Geld geht.', zh: '查看大部分钱花在哪里。', fr: 'Voyez où va la majeure partie de votre argent.', es: 'Ve a dónde va la mayor parte de tu dinero.', tr: 'Paranızın çoğu nereye gidiyor görün.', hi: 'देखें ज्यादा पैसा कहाँ जा रहा है।');
  String get noExpenseCategoriesYet => _v(en: 'No expense categories yet.', ur: 'ابھی expense categories نہیں۔', ar: 'لا توجد فئات مصروفات بعد.', fa: 'هنوز دسته هزینه وجود ندارد.', de: 'Noch keine Ausgabenkategorien.', zh: '暂无支出类别。', fr: 'Aucune catégorie de dépenses.', es: 'Sin categorías de gasto aún.', tr: 'Henüz gider kategorisi yok.', hi: 'अभी expense categories नहीं।');

  String get smartInsight => _v(en: 'Smart Insight', ur: 'Smart Insight', ar: 'رؤية ذكية', fa: 'بینش هوشمند', de: 'Smarte Einsicht', zh: '智能洞察', fr: 'Aperçu intelligent', es: 'Insight inteligente', tr: 'Akıllı İçgörü', hi: 'Smart Insight');
  String get addRecordsForInsights => _v(en: 'Add a few income and expense records to unlock useful spending insights.', ur: 'Useful spending insights کے لیے کچھ income اور expense records add کریں۔', ar: 'أضف بعض سجلات الدخل والمصروفات لفتح رؤى مفيدة.', fa: 'چند رکورد درآمد و هزینه اضافه کنید.', de: 'Fügen Sie einige Einträge hinzu, um Einblicke freizuschalten.', zh: '添加一些收入和支出记录以解锁洞察。', fr: 'Ajoutez quelques revenus et dépenses pour débloquer des aperçus.', es: 'Añade ingresos y gastos para desbloquear insights.', tr: 'İçgörüler için birkaç gelir ve gider ekleyin.', hi: 'Useful insights के लिए income और expense records add करें।');
  String get spentAlmostAllIncome => _v(en: 'You have spent almost all of your monthly income. Review your top categories and reduce non-essential spending.', ur: 'آپ تقریباً ساری monthly income خرچ کر چکے ہیں۔ Top categories review کریں۔', ar: 'لقد أنفقت تقريباً كل دخلك الشهري. راجع الفئات العليا.', fa: 'تقریباً تمام درآمد ماهانه را خرج کرده‌اید. دسته‌ها را بررسی کنید.', de: 'Sie haben fast Ihr gesamtes Monatseinkommen ausgegeben.', zh: '你几乎花完了月收入。检查主要类别。', fr: 'Vous avez presque dépensé tout votre revenu mensuel.', es: 'Has gastado casi todo tu ingreso mensual.', tr: 'Aylık gelirinizin neredeyse tamamını harcadınız.', hi: 'आप लगभग सारी monthly income खर्च कर चुके हैं।');
  String get expensesAboveSeventy => _v(en: 'Your expenses are above 70% of your income. Keep an eye on your spending before the month ends.', ur: 'Expenses income کے 70% سے زیادہ ہیں۔ Month-end سے پہلے spending پر نظر رکھیں۔', ar: 'مصروفاتك فوق 70% من دخلك. راقب الإنفاق قبل نهاية الشهر.', fa: 'هزینه‌ها بالای 70٪ درآمد است. خرج را کنترل کنید.', de: 'Ihre Ausgaben liegen über 70% des Einkommens.', zh: '支出超过收入70%。月末前注意支出。', fr: 'Vos dépenses dépassent 70 % des revenus.', es: 'Tus gastos superan el 70% de ingresos.', tr: 'Giderler gelirinizin %70’ini aştı.', hi: 'Expenses income के 70% से ज्यादा हैं।');
  String highestCategoryInsight(String category) => _v(en: '$category is your highest spending category this month. Consider setting a budget for it.', ur: '$category اس ماہ highest spending category ہے۔ اس کے لیے budget set کریں۔', ar: '$category هي أعلى فئة إنفاق هذا الشهر. فكر في وضع ميزانية لها.', fa: '$category بالاترین دسته هزینه این ماه است. برای آن بودجه تعیین کنید.', de: '$category ist Ihre höchste Ausgabenkategorie. Setzen Sie ein Budget.', zh: '$category 是本月最高支出类别。考虑为其设置预算。', fr: '$category est votre principale catégorie de dépenses.', es: '$category es tu categoría de mayor gasto.', tr: '$category bu ay en yüksek harcama kategoriniz.', hi: '$category इस महीने highest spending category है।');
  String get goodPositiveBalance => _v(en: 'Good job. Your monthly balance is positive so far.', ur: 'Good job۔ ابھی تک monthly balance positive ہے۔', ar: 'عمل جيد. رصيدك الشهري إيجابي حتى الآن.', fa: 'آفرین. مانده ماهانه تاکنون مثبت است.', de: 'Gut gemacht. Ihr Monatsaldo ist bisher positiv.', zh: '做得好。本月余额目前为正。', fr: 'Bien joué. Votre solde mensuel est positif.', es: 'Buen trabajo. Tu saldo mensual es positivo.', tr: 'İyi iş. Aylık bakiyeniz şu ana kadar pozitif.', hi: 'Good job। Monthly balance अभी positive है।');
  String get trackMoreRecords => _v(en: 'Track more records to get more accurate financial insights.', ur: 'زیادہ accurate insights کے لیے مزید records track کریں۔', ar: 'تتبع المزيد من السجلات للحصول على رؤى أدق.', fa: 'برای بینش دقیق‌تر رکوردهای بیشتری ثبت کنید.', de: 'Erfassen Sie mehr Einträge für genauere Einblicke.', zh: '记录更多数据以获得更准确洞察。', fr: 'Suivez plus d’enregistrements pour plus de précision.', es: 'Registra más datos para insights más precisos.', tr: 'Daha doğru içgörüler için daha fazla kayıt tutun.', hi: 'Accurate insights के लिए ज्यादा records track करें।');

  String get monthlyRecordStats => _v(en: 'Monthly Record Stats', ur: 'Monthly Record Stats', ar: 'إحصاءات السجلات الشهرية', fa: 'آمار رکورد ماهانه', de: 'Monatliche Eintragsstatistik', zh: '月度记录统计', fr: 'Stats mensuelles', es: 'Estadísticas mensuales', tr: 'Aylık Kayıt İstatistikleri', hi: 'Monthly Record Stats');
  String get totalRecords => _v(en: 'Total Records', ur: 'Total Records', ar: 'إجمالي السجلات', fa: 'کل رکوردها', de: 'Gesamteinträge', zh: '总记录', fr: 'Total des enregistrements', es: 'Registros totales', tr: 'Toplam Kayıt', hi: 'Total Records');
  String get incomeRecords => _v(en: 'Income Records', ur: 'Income Records', ar: 'سجلات الدخل', fa: 'رکوردهای درآمد', de: 'Einnahmeneinträge', zh: '收入记录', fr: 'Revenus enregistrés', es: 'Registros de ingresos', tr: 'Gelir Kayıtları', hi: 'Income Records');
  String get expenseRecords => _v(en: 'Expense Records', ur: 'Expense Records', ar: 'سجلات المصروفات', fa: 'رکوردهای هزینه', de: 'Ausgabeneinträge', zh: '支出记录', fr: 'Dépenses enregistrées', es: 'Registros de gastos', tr: 'Gider Kayıtları', hi: 'Expense Records');
  String get averageExpense => _v(en: 'Average Expense', ur: 'Average Expense', ar: 'متوسط المصروف', fa: 'میانگین هزینه', de: 'Durchschnittliche Ausgabe', zh: '平均支出', fr: 'Dépense moyenne', es: 'Gasto promedio', tr: 'Ortalama Gider', hi: 'Average Expense');

  String get noAnalyticsYet => _v(en: 'No analytics yet', ur: 'ابھی analytics نہیں', ar: 'لا توجد تحليلات بعد', fa: 'هنوز تحلیلی نیست', de: 'Noch keine Analysen', zh: '暂无分析', fr: 'Aucune analyse', es: 'Sin analíticas aún', tr: 'Henüz analiz yok', hi: 'अभी analytics नहीं');
  String get noAnalyticsMessage => _v(en: 'Add income and expenses to generate monthly analytics.', ur: 'Monthly analytics generate کرنے کے لیے income اور expenses add کریں۔', ar: 'أضف الدخل والمصروفات لإنشاء تحليلات شهرية.', fa: 'برای ایجاد تحلیل ماهانه، درآمد و هزینه اضافه کنید.', de: 'Fügen Sie Einnahmen und Ausgaben hinzu.', zh: '添加收入和支出以生成月度分析。', fr: 'Ajoutez revenus et dépenses pour générer des analyses.', es: 'Añade ingresos y gastos para generar analíticas.', tr: 'Aylık analiz için gelir ve gider ekleyin.', hi: 'Monthly analytics के लिए income और expenses add करें।');
  String get analyticsFailed => _v(en: 'Analytics failed to load', ur: 'Analytics load نہیں ہو سکی', ar: 'فشل تحميل التحليلات', fa: 'تحلیل‌ها بارگذاری نشد', de: 'Analysen konnten nicht geladen werden', zh: '分析加载失败', fr: 'Échec du chargement des analyses', es: 'No se pudieron cargar las analíticas', tr: 'Analizler yüklenemedi', hi: 'Analytics load नहीं हुई');

  String categoryName(String value) {
    switch (value) {
      case 'Food':
        return _v(en: 'Food', ur: 'کھانا', ar: 'طعام', fa: 'غذا', de: 'Essen', zh: '餐饮', fr: 'Nourriture', es: 'Comida', tr: 'Yemek', hi: 'भोजन');
      case 'Transport':
        return _v(en: 'Transport', ur: 'ٹرانسپورٹ', ar: 'النقل', fa: 'حمل‌ونقل', de: 'Transport', zh: '交通', fr: 'Transport', es: 'Transporte', tr: 'Ulaşım', hi: 'यातायात');
      case 'Shopping':
        return _v(en: 'Shopping', ur: 'Shopping', ar: 'تسوق', fa: 'خرید', de: 'Einkaufen', zh: '购物', fr: 'Shopping', es: 'Compras', tr: 'Alışveriş', hi: 'खरीदारी');
      case 'Bills':
        return _v(en: 'Bills', ur: 'بلز', ar: 'فواتير', fa: 'قبض‌ها', de: 'Rechnungen', zh: '账单', fr: 'Factures', es: 'Facturas', tr: 'Faturalar', hi: 'बिल');
      case 'Health':
        return _v(en: 'Health', ur: 'صحت', ar: 'الصحة', fa: 'سلامت', de: 'Gesundheit', zh: '健康', fr: 'Santé', es: 'Salud', tr: 'Sağlık', hi: 'स्वास्थ्य');
      case 'Education':
        return _v(en: 'Education', ur: 'تعلیم', ar: 'التعليم', fa: 'آموزش', de: 'Bildung', zh: '教育', fr: 'Éducation', es: 'Educación', tr: 'Eğitim', hi: 'शिक्षा');
      case 'Entertainment':
        return _v(en: 'Entertainment', ur: 'تفریح', ar: 'ترفيه', fa: 'سرگرمی', de: 'Unterhaltung', zh: '娱乐', fr: 'Divertissement', es: 'Entretenimiento', tr: 'Eğlence', hi: 'मनोरंजन');
      case 'Travel':
        return _v(en: 'Travel', ur: 'سفر', ar: 'سفر', fa: 'سفر', de: 'Reisen', zh: '旅行', fr: 'Voyage', es: 'Viaje', tr: 'Seyahat', hi: 'यात्रा');
      case 'Salary':
        return _v(en: 'Salary', ur: 'تنخواہ', ar: 'راتب', fa: 'حقوق', de: 'Gehalt', zh: '工资', fr: 'Salaire', es: 'Salario', tr: 'Maaş', hi: 'वेतन');
      case 'Freelance':
        return _v(en: 'Freelance', ur: 'Freelance', ar: 'عمل حر', fa: 'فریلنس', de: 'Freelance', zh: '自由职业', fr: 'Freelance', es: 'Freelance', tr: 'Freelance', hi: 'Freelance');
      case 'Business':
        return _v(en: 'Business', ur: 'کاروبار', ar: 'عمل تجاري', fa: 'کسب‌وکار', de: 'Geschäft', zh: '商业', fr: 'Affaires', es: 'Negocio', tr: 'İş', hi: 'व्यवसाय');
      case 'Gift':
        return _v(en: 'Gift', ur: 'تحفہ', ar: 'هدية', fa: 'هدیه', de: 'Geschenk', zh: '礼物', fr: 'Cadeau', es: 'Regalo', tr: 'Hediye', hi: 'उपहार');
      case 'Investment':
        return _v(en: 'Investment', ur: 'سرمایہ کاری', ar: 'استثمار', fa: 'سرمایه‌گذاری', de: 'Investition', zh: '投资', fr: 'Investissement', es: 'Inversión', tr: 'Yatırım', hi: 'निवेश');
      case 'Other':
      default:
        return _v(en: 'Other', ur: 'دیگر', ar: 'أخرى', fa: 'دیگر', de: 'Andere', zh: '其他', fr: 'Autre', es: 'Otro', tr: 'Diğer', hi: 'अन्य');
    }
  }
}