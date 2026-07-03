import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../budget/providers/budget_providers.dart';
import '../../currency/providers/currency_providers.dart';
import '../../expenses/data/expense_model.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../profile/providers/user_settings_providers.dart';

final reportsDisplayRateProvider =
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

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final summaryAsync = ref.watch(displayMonthSummaryProvider);
    final expensesAsync = ref.watch(currentMonthExpensesProvider);
    final budgetStatus = ref.watch(budgetStatusProvider);
    final displayRateAsync = ref.watch(
      reportsDisplayRateProvider(selectedCurrency),
    );
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _ReportsTexts(languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.reports),
      ),
      body: SafeArea(
        child: summaryAsync.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: error.toString(),
            t: t,
          ),
          data: (summary) {
            return displayRateAsync.when(
              loading: () => const _LoadingState(),
              error: (error, _) => _ErrorState(
                message: error.toString(),
                t: t,
              ),
              data: (displayRate) {
                return expensesAsync.when(
                  loading: () => const _LoadingState(),
                  error: (error, _) => _ErrorState(
                    message: error.toString(),
                    t: t,
                  ),
                  data: (records) {
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 820),
                              child: _ReportsHeaderCard(
                                summary: summary,
                                recordsCount: records.length,
                                budgetStatus: budgetStatus,
                                t: t,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: PdfPreview(
                            canChangeOrientation: false,
                            canChangePageFormat: false,
                            canDebug: false,
                            allowPrinting: true,
                            allowSharing: true,
                            initialPageFormat: PdfPageFormat.a4,
                            pdfFileName:
                                'smartspend_report_${_ReportDateParts.fileMonth(DateTime.now())}_${languageCode}.pdf',
                            build: (format) {
                              return _SmartSpendReportPdf.generate(
                                pageFormat: format,
                                summary: summary,
                                records: records,
                                budgetStatus: budgetStatus,
                                displayRate: displayRate,
                                currency: selectedCurrency,
                                t: t,
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ReportsHeaderCard extends StatelessWidget {
  final MonthlyExpenseSummary summary;
  final int recordsCount;
  final BudgetStatus budgetStatus;
  final _ReportsTexts t;

  const _ReportsHeaderCard({
    required this.summary,
    required this.recordsCount,
    required this.budgetStatus,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        textDirection: t.flutterTextDirection,
        children: [
          CircleAvatar(
            backgroundColor:
                Theme.of(context).colorScheme.primary.withOpacity(0.10),
            child: Icon(
              Icons.picture_as_pdf_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  t.isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  t.monthlyPdfReport,
                  textDirection: t.flutterTextDirection,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${t.monthYear(DateTime.now())} • ${t.recordsCount(recordsCount)} • ${summary.currency}',
                  textDirection: t.flutterTextDirection,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${t.balance}: ${CurrencyFormatter.format(summary.balance, symbol: summary.currency)}',
                  textDirection: t.flutterTextDirection,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (budgetStatus.hasBudget) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${t.budget}: ${(budgetStatus.usedRatio * 100).toStringAsFixed(0)}% ${t.used}',
                    textDirection: t.flutterTextDirection,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartSpendReportPdf {
  static Future<Uint8List> generate({
    required PdfPageFormat pageFormat,
    required MonthlyExpenseSummary summary,
    required List<ExpenseModel> records,
    required BudgetStatus budgetStatus,
    required double displayRate,
    required String currency,
    required _ReportsTexts t,
  }) async {
    final fonts = await _PdfFonts.load(t.code);

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
      ),
    );

    final now = DateTime.now();
    final sortedRecords = [...records]
      ..sort((a, b) => b.date.compareTo(a.date));

    final incomeCount = records
        .where((record) => record.type == ExpenseType.income)
        .length;

    final expenseCount = records
        .where((record) => record.type == ExpenseType.expense)
        .length;

    final categoryTotals = _buildCategoryTotals(
      records: records,
      displayRate: displayRate,
    );

    final topCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) {
          return pw.Directionality(
            textDirection: t.pdfTextDirection,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'SmartSpend AI',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  t.pageOf(
                    context.pageNumber,
                    context.pagesCount,
                  ),
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          );
        },
        build: (context) {
          return [
            _dir(
              t,
              _buildHeader(
                now: now,
                currency: currency,
                t: t,
              ),
            ),
            pw.SizedBox(height: 24),
            _dir(
              t,
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _summaryBox(
                      title: t.income,
                      value: _money(summary.income, currency),
                      color: PdfColors.green700,
                      t: t,
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _summaryBox(
                      title: t.expenses,
                      value: _money(summary.expense, currency),
                      color: PdfColors.red700,
                      t: t,
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _summaryBox(
                      title: t.balance,
                      value: _money(summary.balance, currency),
                      color: summary.balance >= 0
                          ? PdfColors.green700
                          : PdfColors.red700,
                      t: t,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            _dir(
              t,
              _buildOverviewSection(
                recordsCount: records.length,
                incomeCount: incomeCount,
                expenseCount: expenseCount,
                budgetStatus: budgetStatus,
                currency: currency,
                t: t,
              ),
            ),
            pw.SizedBox(height: 20),
            _dir(t, _sectionTitle(t.topSpendingCategories, t)),
            pw.SizedBox(height: 8),
            if (topCategories.isEmpty)
              _dir(t, _emptyText(t.noExpenseCategories, t))
            else
              _dir(
                t,
                _buildCategoryTable(
                  topCategories: topCategories.take(8).toList(),
                  currency: currency,
                  t: t,
                ),
              ),
            pw.SizedBox(height: 22),
            _dir(t, _sectionTitle(t.transactionRecords, t)),
            pw.SizedBox(height: 8),
            if (sortedRecords.isEmpty)
              _dir(t, _emptyText(t.noIncomeExpenseRecords, t))
            else
              _dir(
                t,
                _buildRecordsTable(
                  records: sortedRecords,
                  displayRate: displayRate,
                  currency: currency,
                  t: t,
                ),
              ),
            pw.SizedBox(height: 20),
            _dir(
              t,
              _buildInsight(
                summary: summary,
                t: t,
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _dir(_ReportsTexts t, pw.Widget child) {
    return pw.Directionality(
      textDirection: t.pdfTextDirection,
      child: child,
    );
  }

  static pw.Widget _buildHeader({
    required DateTime now,
    required String currency,
    required _ReportsTexts t,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        color: PdfColors.teal700,
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: t.pdfCrossAxisStart,
              children: [
                pw.Text(
                  'SmartSpend AI',
                  textDirection: pw.TextDirection.ltr,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  t.monthlyFinancialReport,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${t.displayCurrency}: $currency • ${t.monthYear(now)}',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.Text(
            t.fullDate(now),
            style: const pw.TextStyle(
              color: PdfColors.white,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _summaryBox({
    required String title,
    required String value,
    required PdfColor color,
    required _ReportsTexts t,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: PdfColors.grey300,
          width: 1,
        ),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        crossAxisAlignment: t.pdfCrossAxisStart,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey700,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            value,
            textDirection: pw.TextDirection.ltr,
            style: pw.TextStyle(
              fontSize: 15,
              color: color,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildOverviewSection({
    required int recordsCount,
    required int incomeCount,
    required int expenseCount,
    required BudgetStatus budgetStatus,
    required String currency,
    required _ReportsTexts t,
  }) {
    final budgetText = budgetStatus.hasBudget
        ? t.budgetStatusLine(
            limit: _money(budgetStatus.limit, currency),
            usedPercent: (budgetStatus.usedRatio * 100).toStringAsFixed(0),
            remaining: _money(budgetStatus.remaining, currency),
          )
        : t.noMonthlyBudgetSet;

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        crossAxisAlignment: t.pdfCrossAxisStart,
        children: [
          _sectionTitle(t.monthlyOverview, t),
          pw.SizedBox(height: 10),
          _infoLine(t.totalRecords, recordsCount.toString(), t),
          _infoLine(t.incomeRecords, incomeCount.toString(), t),
          _infoLine(t.expenseRecords, expenseCount.toString(), t),
          _infoLine(t.budgetStatus, budgetText, t),
        ],
      ),
    );
  }

  static pw.Widget _buildCategoryTable({
    required List<MapEntry<String, double>> topCategories,
    required String currency,
    required _ReportsTexts t,
  }) {
    final total = topCategories.fold<double>(
      0,
      (sum, item) => sum + item.value,
    );

    final header = t.isRtl
        ? [t.share, t.amount, t.category]
        : [t.category, t.amount, t.share];

    final rows = topCategories.map((item) {
      final percentage = total <= 0 ? 0 : (item.value / total) * 100;
      final category = t.categoryName(item.key);
      final amount = _money(item.value, currency);
      final share = '${percentage.toStringAsFixed(0)}%';

      return t.isRtl ? [share, amount, category] : [category, amount, share];
    }).toList();

    return pw.TableHelper.fromTextArray(
      data: [header, ...rows],
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColors.teal700,
      ),
      cellStyle: const pw.TextStyle(
        fontSize: 9,
      ),
      cellHeight: 28,
      cellAlignment: t.isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
      headerAlignment:
          t.isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
      border: pw.TableBorder.all(
        color: PdfColors.grey300,
        width: 0.6,
      ),
    );
  }

  static pw.Widget _buildRecordsTable({
    required List<ExpenseModel> records,
    required double displayRate,
    required String currency,
    required _ReportsTexts t,
  }) {
    final limitedRecords = records.take(80).toList();

    final header = t.isRtl
        ? [t.amount, t.title, t.category, t.type, t.date]
        : [t.date, t.type, t.category, t.title, t.amount];

    final rows = limitedRecords.map((record) {
      final isIncome = record.type == ExpenseType.income;
      final displayAmount = record.convertedAmount * displayRate;
      final date = t.shortDate(record.date);
      final type = isIncome ? t.income : t.expense;
      final category = t.categoryName(record.category);
      final title = _shortText(record.title, 24);
      final amount = '${isIncome ? '+' : '-'}${_money(displayAmount, currency)}';

      return t.isRtl
          ? [amount, title, category, type, date]
          : [date, type, category, title, amount];
    }).toList();

    return pw.Column(
      crossAxisAlignment: t.pdfCrossAxisStart,
      children: [
        pw.TableHelper.fromTextArray(
          data: [header, ...rows],
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: const pw.BoxDecoration(
            color: PdfColors.teal700,
          ),
          cellStyle: const pw.TextStyle(
            fontSize: 8.5,
          ),
          cellHeight: 25,
          cellAlignment:
              t.isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          headerAlignment:
              t.isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          border: pw.TableBorder.all(
            color: PdfColors.grey300,
            width: 0.6,
          ),
        ),
        if (records.length > 80) ...[
          pw.SizedBox(height: 8),
          pw.Text(
            t.showingFirst80,
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _buildInsight({
    required MonthlyExpenseSummary summary,
    required _ReportsTexts t,
  }) {
    String insight;

    if (summary.income == 0 && summary.expense == 0) {
      insight = t.noRecordsInsight;
    } else if (summary.income > 0 && summary.expense / summary.income >= 0.8) {
      insight = t.expensesAbove80Insight;
    } else if (summary.balance >= 0) {
      insight = t.positiveBalanceInsight;
    } else {
      insight = t.negativeBalanceInsight;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.teal50,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(
          color: PdfColors.teal200,
          width: 0.8,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: t.pdfCrossAxisStart,
        children: [
          pw.Text(
            t.smartInsight,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.teal900,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            insight,
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  static Map<String, double> _buildCategoryTotals({
    required List<ExpenseModel> records,
    required double displayRate,
  }) {
    final totals = <String, double>{};

    for (final record in records) {
      if (record.type != ExpenseType.expense) continue;

      totals[record.category] =
          (totals[record.category] ?? 0) + record.convertedAmount * displayRate;
    }

    return totals;
  }

  static pw.Widget _sectionTitle(String title, _ReportsTexts t) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.grey900,
      ),
    );
  }

  static pw.Widget _infoLine(String label, String value, _ReportsTexts t) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 115,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _emptyText(String text, _ReportsTexts t) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          color: PdfColors.grey700,
        ),
      ),
    );
  }

  static String _money(double value, String currency) {
    return '$currency ${value.toStringAsFixed(2)}';
  }

  static String _shortText(String value, int maxLength) {
    if (value.length <= maxLength) return value;

    return '${value.substring(0, maxLength)}...';
  }
}

class _PdfFonts {
  final pw.Font regular;
  final pw.Font bold;

  const _PdfFonts({
    required this.regular,
    required this.bold,
  });

  static Future<_PdfFonts> load(String languageCode) async {
    switch (languageCode) {
      case 'ur':
      case 'ar':
      case 'fa':
        return _PdfFonts(
          regular: await PdfGoogleFonts.notoNaskhArabicRegular(),
          bold: await PdfGoogleFonts.notoNaskhArabicBold(),
        );
      case 'hi':
        return _PdfFonts(
          regular: await PdfGoogleFonts.notoSansDevanagariRegular(),
          bold: await PdfGoogleFonts.notoSansDevanagariBold(),
        );
      case 'zh':
        return _PdfFonts(
          regular: await PdfGoogleFonts.notoSansSCRegular(),
          bold: await PdfGoogleFonts.notoSansSCBold(),
        );
      default:
        return _PdfFonts(
          regular: await PdfGoogleFonts.notoSansRegular(),
          bold: await PdfGoogleFonts.notoSansBold(),
        );
    }
  }
}

class _ReportDateParts {
  static String fileMonth(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '${year}_$month';
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final _ReportsTexts t;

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
              t.reportFailedToLoad,
              textDirection: t.flutterTextDirection,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message.replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              textDirection: t.flutterTextDirection,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportsTexts {
  final String code;

  const _ReportsTexts(this.code);

  bool get isRtl => code == 'ur' || code == 'ar' || code == 'fa';

  TextDirection get flutterTextDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  pw.TextDirection get pdfTextDirection =>
      isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  pw.CrossAxisAlignment get pdfCrossAxisStart =>
      isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start;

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

  String get reports => _v(
        en: 'Reports',
        ur: 'رپورٹس',
        ar: 'التقارير',
        fa: 'گزارش‌ها',
        de: 'Berichte',
        zh: '报告',
        fr: 'Rapports',
        es: 'Informes',
        tr: 'Raporlar',
        hi: 'रिपोर्ट्स',
      );

  String get monthlyPdfReport => _v(
        en: 'Monthly PDF Report',
        ur: 'ماہانہ پی ڈی ایف رپورٹ',
        ar: 'تقرير PDF الشهري',
        fa: 'گزارش PDF ماهانه',
        de: 'Monatlicher PDF-Bericht',
        zh: '月度 PDF 报告',
        fr: 'Rapport PDF mensuel',
        es: 'Informe PDF mensual',
        tr: 'Aylık PDF Raporu',
        hi: 'मासिक PDF रिपोर्ट',
      );

  String get monthlyFinancialReport => _v(
        en: 'Monthly Financial Report',
        ur: 'ماہانہ مالی رپورٹ',
        ar: 'التقرير المالي الشهري',
        fa: 'گزارش مالی ماهانه',
        de: 'Monatlicher Finanzbericht',
        zh: '月度财务报告',
        fr: 'Rapport financier mensuel',
        es: 'Informe financiero mensual',
        tr: 'Aylık Finans Raporu',
        hi: 'मासिक वित्तीय रिपोर्ट',
      );

  String get reportFailedToLoad => _v(
        en: 'Report failed to load',
        ur: 'رپورٹ لوڈ نہیں ہو سکی',
        ar: 'فشل تحميل التقرير',
        fa: 'گزارش بارگذاری نشد',
        de: 'Bericht konnte nicht geladen werden',
        zh: '报告加载失败',
        fr: 'Échec du chargement du rapport',
        es: 'No se pudo cargar el informe',
        tr: 'Rapor yüklenemedi',
        hi: 'रिपोर्ट लोड नहीं हुई',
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

  String get expense => _v(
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

  String get balance => _v(
        en: 'Balance',
        ur: 'بیلنس',
        ar: 'الرصيد',
        fa: 'مانده',
        de: 'Saldo',
        zh: '余额',
        fr: 'Solde',
        es: 'Saldo',
        tr: 'Bakiye',
        hi: 'बैलेंस',
      );

  String get budget => _v(
        en: 'Budget',
        ur: 'بجٹ',
        ar: 'الميزانية',
        fa: 'بودجه',
        de: 'Budget',
        zh: '预算',
        fr: 'Budget',
        es: 'Presupuesto',
        tr: 'Bütçe',
        hi: 'बजट',
      );

  String get used => _v(
        en: 'used',
        ur: 'استعمال',
        ar: 'مستخدم',
        fa: 'استفاده شده',
        de: 'verwendet',
        zh: '已用',
        fr: 'utilisé',
        es: 'usado',
        tr: 'kullanıldı',
        hi: 'उपयोग',
      );

  String recordsCount(int count) => _v(
        en: '$count records',
        ur: '$count ریکارڈز',
        ar: '$count سجلات',
        fa: '$count رکورد',
        de: '$count Einträge',
        zh: '$count 条记录',
        fr: '$count enregistrements',
        es: '$count registros',
        tr: '$count kayıt',
        hi: '$count रिकॉर्ड',
      );

  String get displayCurrency => _v(
        en: 'Display currency',
        ur: 'ڈسپلے کرنسی',
        ar: 'عملة العرض',
        fa: 'ارز نمایش',
        de: 'Anzeigewährung',
        zh: '显示货币',
        fr: 'Devise d’affichage',
        es: 'Moneda de visualización',
        tr: 'Görüntüleme para birimi',
        hi: 'डिस्प्ले करेंसी',
      );

  String pageOf(int page, int pages) => _v(
        en: 'Page $page of $pages',
        ur: 'صفحہ $page از $pages',
        ar: 'الصفحة $page من $pages',
        fa: 'صفحه $page از $pages',
        de: 'Seite $page von $pages',
        zh: '第 $page 页，共 $pages 页',
        fr: 'Page $page sur $pages',
        es: 'Página $page de $pages',
        tr: 'Sayfa $page / $pages',
        hi: 'पेज $page / $pages',
      );

  String get monthlyOverview => _v(
        en: 'Monthly Overview',
        ur: 'ماہانہ جائزہ',
        ar: 'نظرة شهرية',
        fa: 'نمای کلی ماهانه',
        de: 'Monatsübersicht',
        zh: '月度概览',
        fr: 'Aperçu mensuel',
        es: 'Resumen mensual',
        tr: 'Aylık Genel Bakış',
        hi: 'मासिक सारांश',
      );

  String get totalRecords => _v(
        en: 'Total records',
        ur: 'کل ریکارڈز',
        ar: 'إجمالي السجلات',
        fa: 'کل رکوردها',
        de: 'Gesamteinträge',
        zh: '总记录',
        fr: 'Total',
        es: 'Registros totales',
        tr: 'Toplam kayıt',
        hi: 'कुल रिकॉर्ड',
      );

  String get incomeRecords => _v(
        en: 'Income records',
        ur: 'آمدنی کے ریکارڈز',
        ar: 'سجلات الدخل',
        fa: 'رکوردهای درآمد',
        de: 'Einnahmeneinträge',
        zh: '收入记录',
        fr: 'Revenus',
        es: 'Registros de ingresos',
        tr: 'Gelir kayıtları',
        hi: 'आय रिकॉर्ड',
      );

  String get expenseRecords => _v(
        en: 'Expense records',
        ur: 'اخراجات کے ریکارڈز',
        ar: 'سجلات المصروفات',
        fa: 'رکوردهای هزینه',
        de: 'Ausgabeneinträge',
        zh: '支出记录',
        fr: 'Dépenses',
        es: 'Registros de gastos',
        tr: 'Gider kayıtları',
        hi: 'खर्च रिकॉर्ड',
      );

  String get budgetStatus => _v(
        en: 'Budget status',
        ur: 'بجٹ اسٹیٹس',
        ar: 'حالة الميزانية',
        fa: 'وضعیت بودجه',
        de: 'Budgetstatus',
        zh: '预算状态',
        fr: 'Statut budget',
        es: 'Estado del presupuesto',
        tr: 'Bütçe durumu',
        hi: 'बजट स्थिति',
      );

  String get noMonthlyBudgetSet => _v(
        en: 'No monthly budget set',
        ur: 'ماہانہ بجٹ سیٹ نہیں ہے',
        ar: 'لا توجد ميزانية شهرية',
        fa: 'بودجه ماهانه تنظیم نشده',
        de: 'Kein Monatsbudget festgelegt',
        zh: '未设置月度预算',
        fr: 'Aucun budget mensuel',
        es: 'Sin presupuesto mensual',
        tr: 'Aylık bütçe yok',
        hi: 'मासिक बजट सेट नहीं है',
      );

  String budgetStatusLine({
    required String limit,
    required String usedPercent,
    required String remaining,
  }) =>
      _v(
        en: '$limit limit • $usedPercent% used • $remaining remaining',
        ur: 'حد $limit • $usedPercent% استعمال • باقی $remaining',
        ar: 'الحد $limit • مستخدم $usedPercent% • متبقي $remaining',
        fa: 'حد $limit • $usedPercent% استفاده شده • $remaining باقی',
        de: '$limit Limit • $usedPercent% verwendet • $remaining übrig',
        zh: '限额 $limit • 已用 $usedPercent% • 剩余 $remaining',
        fr: 'Limite $limit • $usedPercent% utilisé • $remaining restant',
        es: 'Límite $limit • $usedPercent% usado • $remaining restante',
        tr: '$limit limit • $usedPercent% kullanıldı • $remaining kaldı',
        hi: '$limit सीमा • $usedPercent% उपयोग • $remaining बाकी',
      );

  String get topSpendingCategories => _v(
        en: 'Top Spending Categories',
        ur: 'سب سے زیادہ خرچ والی کیٹیگریز',
        ar: 'أعلى فئات الإنفاق',
        fa: 'دسته‌های اصلی هزینه',
        de: 'Top-Ausgabenkategorien',
        zh: '最高支出类别',
        fr: 'Principales catégories',
        es: 'Principales categorías',
        tr: 'En Çok Harcama Kategorileri',
        hi: 'सबसे अधिक खर्च वाली कैटेगरीज़',
      );

  String get noExpenseCategories => _v(
        en: 'No expense categories available for this month.',
        ur: 'اس ماہ اخراجات کی کوئی کیٹیگری موجود نہیں۔',
        ar: 'لا توجد فئات مصروفات لهذا الشهر.',
        fa: 'دسته هزینه‌ای برای این ماه موجود نیست.',
        de: 'Keine Ausgabenkategorien für diesen Monat verfügbar.',
        zh: '本月没有支出类别。',
        fr: 'Aucune catégorie de dépenses ce mois-ci.',
        es: 'No hay categorías de gasto este mes.',
        tr: 'Bu ay gider kategorisi yok.',
        hi: 'इस महीने कोई खर्च कैटेगरी उपलब्ध नहीं।',
      );

  String get transactionRecords => _v(
        en: 'Transaction Records',
        ur: 'ٹرانزیکشن ریکارڈز',
        ar: 'سجلات المعاملات',
        fa: 'رکوردهای تراکنش',
        de: 'Transaktionsaufzeichnungen',
        zh: '交易记录',
        fr: 'Transactions',
        es: 'Registros de transacciones',
        tr: 'İşlem Kayıtları',
        hi: 'लेन دین रिकॉर्ड',
      );

  String get noIncomeExpenseRecords => _v(
        en: 'No income or expense records available.',
        ur: 'آمدنی یا اخراجات کا کوئی ریکارڈ موجود نہیں۔',
        ar: 'لا توجد سجلات دخل أو مصروفات.',
        fa: 'رکورد درآمد یا هزینه موجود نیست.',
        de: 'Keine Einnahmen- oder Ausgabeneinträge verfügbar.',
        zh: '没有收入或支出记录。',
        fr: 'Aucun revenu ou dépense disponible.',
        es: 'No hay ingresos ni gastos disponibles.',
        tr: 'Gelir veya gider kaydı yok.',
        hi: 'आय या खर्च का कोई रिकॉर्ड उपलब्ध नहीं।',
      );

  String get showingFirst80 => _v(
        en: 'Showing first 80 records only.',
        ur: 'صرف پہلے 80 ریکارڈز دکھائے جا رہے ہیں۔',
        ar: 'يتم عرض أول 80 سجلاً فقط.',
        fa: 'فقط ۸۰ رکورد اول نمایش داده می‌شود.',
        de: 'Es werden nur die ersten 80 Einträge angezeigt.',
        zh: '仅显示前 80 条记录。',
        fr: 'Affichage des 80 premiers enregistrements seulement.',
        es: 'Solo se muestran los primeros 80 registros.',
        tr: 'Yalnızca ilk 80 kayıt gösteriliyor.',
        hi: 'सिर्फ पहले 80 रिकॉर्ड दिखाए जा रहे हैं।',
      );

  String get date => _v(en: 'Date', ur: 'تاریخ', ar: 'التاريخ', fa: 'تاریخ', de: 'Datum', zh: '日期', fr: 'Date', es: 'Fecha', tr: 'Tarih', hi: 'तारीख');
  String get type => _v(en: 'Type', ur: 'قسم', ar: 'النوع', fa: 'نوع', de: 'Typ', zh: '类型', fr: 'Type', es: 'Tipo', tr: 'Tür', hi: 'प्रकार');
  String get category => _v(en: 'Category', ur: 'کیٹیگری', ar: 'الفئة', fa: 'دسته', de: 'Kategorie', zh: '类别', fr: 'Catégorie', es: 'Categoría', tr: 'Kategori', hi: 'कैटेगरी');
  String get title => _v(en: 'Title', ur: 'عنوان', ar: 'العنوان', fa: 'عنوان', de: 'Titel', zh: '标题', fr: 'Titre', es: 'Título', tr: 'Başlık', hi: 'शीर्षक');
  String get amount => _v(en: 'Amount', ur: 'رقم', ar: 'المبلغ', fa: 'مبلغ', de: 'Betrag', zh: '金额', fr: 'Montant', es: 'Importe', tr: 'Tutar', hi: 'राशि');
  String get share => _v(en: 'Share', ur: 'حصہ', ar: 'النسبة', fa: 'سهم', de: 'Anteil', zh: '占比', fr: 'Part', es: 'Porcentaje', tr: 'Pay', hi: 'हिस्सा');

  String get smartInsight => _v(
        en: 'Smart Insight',
        ur: 'سمارٹ تجزیہ',
        ar: 'رؤية ذكية',
        fa: 'بینش هوشمند',
        de: 'Smarte Einsicht',
        zh: '智能洞察',
        fr: 'Aperçu intelligent',
        es: 'Insight inteligente',
        tr: 'Akıllı İçgörü',
        hi: 'स्मार्ट इनसाइट',
      );

  String get noRecordsInsight => _v(
        en: 'No records have been added this month. Add income and expenses to generate better insights.',
        ur: 'اس ماہ کوئی ریکارڈ شامل نہیں کیا گیا۔ بہتر تجزیے کے لیے آمدنی اور اخراجات شامل کریں۔',
        ar: 'لم تتم إضافة سجلات هذا الشهر. أضف الدخل والمصروفات للحصول على رؤى أفضل.',
        fa: 'این ماه رکوردی اضافه نشده است. برای بینش بهتر درآمد و هزینه اضافه کنید.',
        de: 'Diesen Monat wurden keine Einträge hinzugefügt. Fügen Sie Einnahmen und Ausgaben hinzu.',
        zh: '本月尚未添加记录。添加收入和支出以生成更好的洞察。',
        fr: 'Aucun enregistrement ce mois-ci. Ajoutez revenus et dépenses pour de meilleurs aperçus.',
        es: 'No se agregaron registros este mes. Añade ingresos y gastos.',
        tr: 'Bu ay kayıt eklenmedi. Daha iyi içgörüler için gelir ve gider ekleyin.',
        hi: 'इस महीने कोई रिकॉर्ड नहीं जोड़ा गया। बेहतर इनसाइट के लिए आय और खर्च जोड़ें।',
      );

  String get expensesAbove80Insight => _v(
        en: 'Expenses are above 80% of income this month. Review top categories and reduce non-essential spending.',
        ur: 'اس ماہ اخراجات آمدنی کے 80% سے زیادہ ہیں۔ بڑی کیٹیگریز دیکھیں اور غیر ضروری خرچ کم کریں۔',
        ar: 'المصروفات أعلى من 80% من الدخل هذا الشهر. راجع الفئات الأعلى وقلل الإنفاق غير الضروري.',
        fa: 'هزینه‌ها این ماه بیش از ۸۰٪ درآمد هستند. دسته‌های اصلی را بررسی و هزینه غیرضروری را کم کنید.',
        de: 'Ausgaben liegen über 80% des Einkommens. Prüfen Sie Top-Kategorien und reduzieren Sie unnötige Ausgaben.',
        zh: '本月支出超过收入的 80%。查看主要类别并减少非必要支出。',
        fr: 'Les dépenses dépassent 80 % des revenus. Vérifiez les principales catégories.',
        es: 'Los gastos superan el 80% de ingresos. Revisa categorías y reduce gastos no esenciales.',
        tr: 'Giderler gelirin %80’inden fazla. Kategorileri inceleyin ve gereksiz harcamayı azaltın.',
        hi: 'खर्च आय के 80% से ज्यादा हैं। टॉप कैटेगरी देखें और गैर-जरूरी खर्च कम करें।',
      );

  String get positiveBalanceInsight => _v(
        en: 'The monthly balance is positive. Current spending is within income.',
        ur: 'ماہانہ بیلنس مثبت ہے۔ موجودہ خرچ آمدنی کے اندر ہے۔',
        ar: 'الرصيد الشهري إيجابي. الإنفاق الحالي ضمن الدخل.',
        fa: 'مانده ماهانه مثبت است. هزینه فعلی در محدوده درآمد است.',
        de: 'Der Monatssaldo ist positiv. Aktuelle Ausgaben liegen innerhalb des Einkommens.',
        zh: '月度余额为正。当前支出在收入范围内。',
        fr: 'Le solde mensuel est positif. Les dépenses restent dans les revenus.',
        es: 'El saldo mensual es positivo. El gasto está dentro de ingresos.',
        tr: 'Aylık bakiye pozitif. Harcama gelirin içinde.',
        hi: 'मासिक बैलेंस पॉजिटिव है। मौजूदा खर्च आय के अंदर है।',
      );

  String get negativeBalanceInsight => _v(
        en: 'Expenses are higher than income this month. Review recent transactions and budget limits.',
        ur: 'اس ماہ اخراجات آمدنی سے زیادہ ہیں۔ حالیہ ٹرانزیکشنز اور بجٹ حدود کا جائزہ لیں۔',
        ar: 'المصروفات أعلى من الدخل هذا الشهر. راجع المعاملات والميزانية.',
        fa: 'هزینه‌ها این ماه بیشتر از درآمد است. تراکنش‌ها و بودجه را بررسی کنید.',
        de: 'Ausgaben sind höher als Einnahmen. Prüfen Sie Transaktionen und Budgetlimits.',
        zh: '本月支出高于收入。查看最近交易和预算限额。',
        fr: 'Les dépenses dépassent les revenus. Vérifiez transactions et budget.',
        es: 'Los gastos superan ingresos. Revisa transacciones y límites.',
        tr: 'Giderler gelirden yüksek. İşlemleri ve bütçeyi inceleyin.',
        hi: 'खर्च आय से ज्यादा हैं। हालिया लेन-देन और बजट सीमा देखें।',
      );

  String monthYear(DateTime date) {
    return _v(
      en: '${_englishMonths[date.month - 1]} ${date.year}',
      ur: '${_urduMonths[date.month - 1]} ${date.year}',
      ar: '${_arabicMonths[date.month - 1]} ${date.year}',
      fa: '${_persianMonths[date.month - 1]} ${date.year}',
      de: '${_germanMonths[date.month - 1]} ${date.year}',
      zh: '${date.year}年${date.month}月',
      fr: '${_frenchMonths[date.month - 1]} ${date.year}',
      es: '${_spanishMonths[date.month - 1]} ${date.year}',
      tr: '${_turkishMonths[date.month - 1]} ${date.year}',
      hi: '${_hindiMonths[date.month - 1]} ${date.year}',
    );
  }

  String fullDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return _v(
      en: '$day ${_englishMonthsShort[date.month - 1]} ${date.year}',
      ur: '$day ${_urduMonths[date.month - 1]} ${date.year}',
      ar: '$day ${_arabicMonths[date.month - 1]} ${date.year}',
      fa: '$day ${_persianMonths[date.month - 1]} ${date.year}',
      de: '$day. ${_germanMonths[date.month - 1]} ${date.year}',
      zh: '${date.year}年${date.month}月$day日',
      fr: '$day ${_frenchMonths[date.month - 1]} ${date.year}',
      es: '$day ${_spanishMonths[date.month - 1]} ${date.year}',
      tr: '$day ${_turkishMonths[date.month - 1]} ${date.year}',
      hi: '$day ${_hindiMonths[date.month - 1]} ${date.year}',
    );
  }

  String shortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return _v(
      en: '$day ${_englishMonthsShort[date.month - 1]}',
      ur: '$day ${_urduMonths[date.month - 1]}',
      ar: '$day ${_arabicMonths[date.month - 1]}',
      fa: '$day ${_persianMonths[date.month - 1]}',
      de: '$day. ${_germanMonthsShort[date.month - 1]}',
      zh: '${date.month}月$day日',
      fr: '$day ${_frenchMonthsShort[date.month - 1]}',
      es: '$day ${_spanishMonthsShort[date.month - 1]}',
      tr: '$day ${_turkishMonthsShort[date.month - 1]}',
      hi: '$day ${_hindiMonths[date.month - 1]}',
    );
  }

  String categoryName(String value) {
    switch (value) {
      case 'Food':
        return _v(en: 'Food', ur: 'کھانا', ar: 'طعام', fa: 'غذا', de: 'Essen', zh: '餐饮', fr: 'Nourriture', es: 'Comida', tr: 'Yemek', hi: 'भोजन');
      case 'Transport':
        return _v(en: 'Transport', ur: 'ٹرانسپورٹ', ar: 'النقل', fa: 'حمل‌ونقل', de: 'Transport', zh: '交通', fr: 'Transport', es: 'Transporte', tr: 'Ulaşım', hi: 'यातायात');
      case 'Shopping':
        return _v(en: 'Shopping', ur: 'خریداری', ar: 'تسوق', fa: 'خرید', de: 'Einkaufen', zh: '购物', fr: 'Shopping', es: 'Compras', tr: 'Alışveriş', hi: 'खरीदारी');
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
        return _v(en: 'Freelance', ur: 'فری لانس', ar: 'عمل حر', fa: 'فریلنس', de: 'Freelance', zh: '自由职业', fr: 'Freelance', es: 'Freelance', tr: 'Freelance', hi: 'फ्रीलांस');
      case 'Business':
        return _v(en: 'Business', ur: 'کاروبار', ar: 'عمل تجاري', fa: 'کسب‌وکار', de: 'Geschäft', zh: '商业', fr: 'Affaires', es: 'Negocio', tr: 'İş', hi: 'व्यवसाय');
      case 'Gift':
        return _v(en: 'Gift', ur: 'تحفہ', ar: 'هدية', fa: 'هدیه', de: 'Geschenk', zh: '礼物', fr: 'Cadeau', es: 'Regalo', tr: 'Hediye', hi: 'उपहार');
      case 'Investment':
        return _v(en: 'Investment', ur: 'سرمایہ کاری', ar: 'استثمار', fa: 'سرمایه‌گذاری', de: 'Investition', zh: '投资', fr: 'Investissement', es: 'Inversión', tr: 'Yatırım', hi: 'निवेश');
      case 'Rent':
        return _v(en: 'Rent', ur: 'کرایہ', ar: 'الإيجار', fa: 'اجاره', de: 'Miete', zh: '租金', fr: 'Loyer', es: 'Renta', tr: 'Kira', hi: 'किराया');
      case 'Internet':
        return _v(en: 'Internet', ur: 'انٹرنیٹ', ar: 'الإنترنت', fa: 'اینترنت', de: 'Internet', zh: '网络', fr: 'Internet', es: 'Internet', tr: 'İnternet', hi: 'इंटरनेट');
      case 'Subscriptions':
        return _v(en: 'Subscriptions', ur: 'سبسکرپشنز', ar: 'الاشتراكات', fa: 'اشتراک‌ها', de: 'Abonnements', zh: '订阅', fr: 'Abonnements', es: 'Suscripciones', tr: 'Abonelikler', hi: 'सब्सक्रिप्शन');
      case 'Loan':
        return _v(en: 'Loan', ur: 'قرض', ar: 'قرض', fa: 'وام', de: 'Kredit', zh: '贷款', fr: 'Prêt', es: 'Préstamo', tr: 'Kredi', hi: 'लोन');
      case 'Insurance':
        return _v(en: 'Insurance', ur: 'انشورنس', ar: 'التأمين', fa: 'بیمه', de: 'Versicherung', zh: '保险', fr: 'Assurance', es: 'Seguro', tr: 'Sigorta', hi: 'बीमा');
      case 'Other':
      default:
        return _v(en: 'Other', ur: 'دیگر', ar: 'أخرى', fa: 'دیگر', de: 'Andere', zh: '其他', fr: 'Autre', es: 'Otro', tr: 'Diğer', hi: 'अन्य');
    }
  }

  static const _englishMonths = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _englishMonthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _urduMonths = [
    'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون',
    'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر',
  ];
  static const _arabicMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  static const _persianMonths = [
    'ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن',
    'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر',
  ];
  static const _germanMonths = [
    'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
    'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
  ];
  static const _germanMonthsShort = [
    'Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun',
    'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez',
  ];
  static const _frenchMonths = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];
  static const _frenchMonthsShort = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];
  static const _spanishMonths = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  static const _spanishMonthsShort = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  static const _turkishMonths = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  static const _turkishMonthsShort = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
    'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
  ];
  static const _hindiMonths = [
    'जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून',
    'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर',
  ];
}
