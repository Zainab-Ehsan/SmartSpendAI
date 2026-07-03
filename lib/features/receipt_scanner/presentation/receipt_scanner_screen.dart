import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../currency/providers/currency_providers.dart';
import '../../expenses/data/expense_model.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../profile/data/user_settings_model.dart';
import '../../profile/providers/user_settings_providers.dart';

class ReceiptScannerScreen extends ConsumerStatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  ConsumerState<ReceiptScannerScreen> createState() =>
      _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends ConsumerState<ReceiptScannerScreen> {
  final _receiptTextController = TextEditingController();
  final _merchantController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();

  String _selectedCurrency = 'PKR';
  String _selectedCategory = 'Food';
  DateTime _selectedDate = DateTime.now();

  bool _isScanning = false;
  bool _isParsing = false;
  bool _isSaving = false;
  bool _hasParsed = false;

  String? _pickedImageName;
  String? _amountSourceLine;
  String? _scanWarning;
  double _parseConfidence = 0;

  static const String _storageBaseCurrency = 'PKR';

  final List<String> _currencies = UserSettingsModel.supportedBaseCurrencies;

  final List<String> _categories = const [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Health',
    'Education',
    'Entertainment',
    'Travel',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    final selectedBaseCurrency = ref.read(selectedBaseCurrencyProvider);
    _selectedCurrency =
        _currencies.contains(selectedBaseCurrency) ? selectedBaseCurrency : 'PKR';
  }

  @override
  void dispose() {
    _receiptTextController.dispose();
    _merchantController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  Future<void> _scanReceiptImage({
    required ImageSource source,
    required _ReceiptTexts t,
  }) async {
    if (_isScanning || _isSaving) return;

    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1800,
      );

      if (image == null) return;

      setState(() {
        _isScanning = true;
        _pickedImageName = image.name;
        _scanWarning = null;
      });

      if (kIsWeb) {
        setState(() {
          _isScanning = false;
          _scanWarning = t.ocrNotAvailableOnWeb;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.ocrNotAvailableOnWeb)),
        );
        return;
      }

      final extractedText = await _readTextFromImage(image.path);

      if (!mounted) return;

      if (extractedText.trim().isEmpty) {
        setState(() {
          _isScanning = false;
          _scanWarning = t.noTextFound;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.noTextFound)),
        );
        return;
      }

      _receiptTextController.text = extractedText.trim();

      final result = _ReceiptParser.parse(text: extractedText, t: t);
      _applyParseResult(result);

      setState(() {
        _isScanning = false;
      });

      if (result.canAutoSave) {
        await _saveAsExpense(t, autoSave: true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.scannedReviewBeforeSaving)),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
        _scanWarning = e.toString().replaceFirst('Exception: ', '');
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<String> _readTextFromImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final recognizedText = await textRecognizer.processImage(inputImage);
      return recognizedText.text;
    } finally {
      await textRecognizer.close();
    }
  }

  Future<void> _analyzeReceiptText(_ReceiptTexts t) async {
    final text = _receiptTextController.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.pasteReceiptTextFirst)),
      );
      return;
    }

    setState(() {
      _isParsing = true;
      _scanWarning = null;
    });

    await Future.delayed(const Duration(milliseconds: 250));

    final result = _ReceiptParser.parse(text: text, t: t);
    _applyParseResult(result);

    setState(() {
      _isParsing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.amount > 0 ? t.receiptAnalyzed : t.amountNotFoundReview,
        ),
      ),
    );
  }

  void _applyParseResult(_ReceiptParseResult result) {
    setState(() {
      _merchantController.text = result.merchant;
      _amountController.text = result.amount <= 0
          ? ''
          : result.amount.toStringAsFixed(
              result.amount.truncateToDouble() == result.amount ? 0 : 2,
            );
      _selectedDate = result.date ?? DateTime.now();
      _selectedCategory =
          _categories.contains(result.category) ? result.category : 'Other';
      _noteController.text = result.note;
      _amountSourceLine = result.amountSourceLine;
      _parseConfidence = result.confidence;
      _scanWarning = result.warning;
      _hasParsed = true;
    });
  }

  Future<void> _saveAsExpense(
    _ReceiptTexts t, {
    bool autoSave = false,
  }) async {
    final merchant = _merchantController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    if (merchant.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.enterMerchant)),
      );
      return;
    }

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.validAmount)),
      );
      return;
    }

    if (autoSave && _parseConfidence < 0.80) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.lowConfidenceManualSave)),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final conversion = await _convertToStorageCurrency(
        amount: amount,
        currency: _selectedCurrency,
      );

      final sourceLine = _amountSourceLine == null || _amountSourceLine!.isEmpty
          ? null
          : '${t.amountDetectedFrom}: ${_amountSourceLine!}';
      final manualNote = _noteController.text.trim();
      final noteParts = [
        if (sourceLine != null) sourceLine,
        if (manualNote.isNotEmpty) manualNote,
      ];

      final expense = ExpenseModel(
        id: '',
        title: merchant,
        amount: amount,
        currency: _selectedCurrency,
        baseCurrency: _storageBaseCurrency,
        convertedAmount: conversion.convertedAmount,
        exchangeRate: conversion.exchangeRate,
        category: _selectedCategory,
        type: ExpenseType.expense,
        note: noteParts.isEmpty ? null : noteParts.join('\n'),
        date: _selectedDate,
        createdAt: null,
        updatedAt: null,
      );

      await ref.read(expenseRepositoryProvider).addExpense(expense);

      ref.invalidate(recentExpensesProvider);
      ref.invalidate(currentMonthExpensesProvider);
      ref.invalidate(currentMonthSummaryProvider);
      ref.invalidate(displayMonthSummaryProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            autoSave
                ? t.receiptScannedAndSaved(_selectedCurrency)
                : t.receiptSaved(_selectedCurrency),
          ),
        ),
      );

      _clearAll();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<_ConversionResult> _convertToStorageCurrency({
    required double amount,
    required String currency,
  }) async {
    if (currency == _storageBaseCurrency) {
      return _ConversionResult(convertedAmount: amount, exchangeRate: 1);
    }

    final exchange = await ref.read(currencyRepositoryProvider).getExchangeRate(
          baseCurrency: currency,
          targetCurrency: _storageBaseCurrency,
          amount: amount,
        );

    return _ConversionResult(
      convertedAmount: exchange.convertedAmount,
      exchangeRate: exchange.rate,
    );
  }

  void _clearAll() {
    _receiptTextController.clear();
    _merchantController.clear();
    _amountController.clear();
    _noteController.clear();

    final selectedBaseCurrency = ref.read(selectedBaseCurrencyProvider);

    setState(() {
      _selectedCurrency = _currencies.contains(selectedBaseCurrency)
          ? selectedBaseCurrency
          : 'PKR';
      _selectedCategory = 'Food';
      _selectedDate = DateTime.now();
      _hasParsed = false;
      _pickedImageName = null;
      _amountSourceLine = null;
      _scanWarning = null;
      _parseConfidence = 0;
    });
  }

  void _loadSampleReceipt() {
    _receiptTextController.text = '''
STARBUCKS COFFEE
Belfast City Centre

Date: 27/06/2026
Latte                 4.50
Sandwich              6.20
VAT                   1.07

TOTAL                11.77

Paid by card
Thank you
''';
  }

  @override
  Widget build(BuildContext context) {
    final selectedBaseCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _ReceiptTexts(languageCode);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.receiptScanner),
        actions: [
          IconButton(
            tooltip: t.clear,
            onPressed: _isSaving || _isScanning ? null : _clearAll,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ScannerHeroCard(
                      selectedBaseCurrency: selectedBaseCurrency,
                      t: t,
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.scanReceiptImage,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.scanReceiptSubtitle,
                            style: TextStyle(
                              height: 1.4,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isScanning || _isSaving
                                      ? null
                                      : () => _scanReceiptImage(
                                            source: ImageSource.gallery,
                                            t: t,
                                          ),
                                  icon: const Icon(Icons.photo_library_outlined),
                                  label: Text(t.pickFromGallery),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _isScanning || _isSaving
                                      ? null
                                      : () => _scanReceiptImage(
                                            source: ImageSource.camera,
                                            t: t,
                                          ),
                                  icon: _isScanning
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.photo_camera_outlined),
                                  label: Text(
                                    _isScanning ? t.scanning : t.takePhoto,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_pickedImageName != null) ...[
                            const SizedBox(height: 12),
                            _StatusInfoBox(
                              icon: Icons.image_outlined,
                              text: t.selectedImage(_pickedImageName!),
                              color: colorScheme.primary,
                            ),
                          ],
                          if (_scanWarning != null) ...[
                            const SizedBox(height: 12),
                            _StatusInfoBox(
                              icon: Icons.info_outline_rounded,
                              text: _scanWarning!,
                              color: const Color(0xFFF59E0B),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.receiptTextFallback,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.pasteSubtitle,
                            style: TextStyle(
                              height: 1.4,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _receiptTextController,
                            minLines: 7,
                            maxLines: 12,
                            decoration: InputDecoration(
                              labelText: t.receiptText,
                              hintText: t.receiptTextHint,
                              alignLabelWithHint: true,
                              prefixIcon:
                                  const Icon(Icons.receipt_long_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isSaving || _isScanning
                                      ? null
                                      : _loadSampleReceipt,
                                  icon: const Icon(Icons.auto_fix_high_rounded),
                                  label: Text(t.sample),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed:
                                      _isParsing || _isSaving || _isScanning
                                          ? null
                                          : () => _analyzeReceiptText(t),
                                  icon: _isParsing
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.document_scanner_rounded),
                                  label:
                                      Text(_isParsing ? t.reading : t.analyze),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.reviewResult,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              if (_hasParsed)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _parseConfidence >= 0.80
                                        ? const Color(0xFF16A34A)
                                            .withOpacity(0.12)
                                        : const Color(0xFFF59E0B)
                                            .withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _parseConfidence >= 0.80
                                        ? t.exactTotalFound
                                        : t.needsReview,
                                    style: TextStyle(
                                      color: _parseConfidence >= 0.80
                                          ? const Color(0xFF16A34A)
                                          : const Color(0xFFF59E0B),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.reviewSubtitle,
                            style: TextStyle(
                              height: 1.4,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (_amountSourceLine != null) ...[
                            const SizedBox(height: 12),
                            _StatusInfoBox(
                              icon: Icons.check_circle_outline_rounded,
                              text: t.amountDetectedFromLine(_amountSourceLine!),
                              color: const Color(0xFF16A34A),
                            ),
                          ],
                          const SizedBox(height: 18),
                          TextField(
                            controller: _merchantController,
                            decoration: InputDecoration(
                              labelText: t.merchantTitle,
                              hintText: t.merchantHint,
                              prefixIcon: const Icon(Icons.storefront_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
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
                              labelText: t.totalAmount,
                              hintText: t.amountHint,
                              prefixIcon: const Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedCurrency,
                            decoration: InputDecoration(
                              labelText: t.currency,
                              prefixIcon:
                                  const Icon(Icons.currency_exchange_rounded),
                            ),
                            items: _currencies.map((currency) {
                              return DropdownMenuItem(
                                value: currency,
                                child: Text(currency),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedCurrency = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            decoration: InputDecoration(
                              labelText: t.category,
                              prefixIcon: const Icon(Icons.category_outlined),
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem(
                                value: category,
                                child: Text(t.categoryName(category)),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedCategory = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: _isSaving ? null : _pickDate,
                            borderRadius: BorderRadius.circular(16),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: t.date,
                                prefixIcon:
                                    const Icon(Icons.calendar_month_outlined),
                              ),
                              child: Text(
                                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _noteController,
                            minLines: 2,
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: t.noteOptional,
                              hintText: t.noteHint,
                              prefixIcon: const Icon(Icons.notes_rounded),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _ConversionInfoCard(
                            selectedCurrency: _selectedCurrency,
                            selectedBaseCurrency: selectedBaseCurrency,
                            t: t,
                          ),
                          const SizedBox(height: 22),
                          CustomButton(
                            text: t.saveAsExpense,
                            isLoading: _isSaving,
                            onPressed: () => _saveAsExpense(t),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerHeroCard extends StatelessWidget {
  final String selectedBaseCurrency;
  final _ReceiptTexts t;

  const _ScannerHeroCard({
    required this.selectedBaseCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            const Color(0xFF0F766E),
            const Color(0xFF2563EB),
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
      child: Row(
        children: [
          Container(
            height: 62,
            width: 62,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: const Icon(
              Icons.document_scanner_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.smartReceiptReader,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.heroSubtitle(selectedBaseCurrency),
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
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

class _StatusInfoBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StatusInfoBox({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversionInfoCard extends StatelessWidget {
  final String selectedCurrency;
  final String selectedBaseCurrency;
  final _ReceiptTexts t;

  const _ConversionInfoCard({
    required this.selectedCurrency,
    required this.selectedBaseCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final sameCurrency = selectedCurrency == selectedBaseCurrency;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              sameCurrency
                  ? t.currencyMatches
                  : t.currencyConverted(selectedBaseCurrency),
              style: TextStyle(
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptTexts {
  final String code;

  const _ReceiptTexts(this.code);

  String _v({
    required String en,
    String? ur,
    String? hi,
    String? ar,
    String? fa,
    String? de,
    String? zh,
    String? fr,
    String? es,
    String? tr,
  }) {
    switch (code) {
      case 'ur':
        return ur ?? en;
      case 'hi':
        return hi ?? en;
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
      case 'en':
      default:
        return en;
    }
  }

  String get receiptScanner => _v(en: 'Receipt Scanner', ur: 'رسید سکینر', hi: 'रसीद स्कैनर');
  String get clear => _v(en: 'Clear', ur: 'صاف کریں', hi: 'साफ़ करें');
  String get smartReceiptReader => _v(en: 'Smart Receipt Reader', ur: 'سمارٹ رسید ریڈر', hi: 'स्मार्ट रसीद रीडर');
  String heroSubtitle(String currency) => _v(en: 'Pick a receipt from gallery or take a photo. The app extracts the final total only and saves it in $currency.', ur: 'Gallery سے رسید منتخب کریں یا camera سے تصویر لیں۔ App صرف final total نکال کر $currency میں save کرے گی۔', hi: 'Gallery से receipt चुनें या camera से photo लें। App केवल final total निकालकर $currency में save करेगी।');
  String get scanReceiptImage => _v(en: 'Scan Receipt Image', ur: 'رسید امیج سکین کریں', hi: 'रसीद इमेज स्कैन करें');
  String get scanReceiptSubtitle => _v(en: 'Use gallery or camera. Auto-save happens only when the final total line is detected with high confidence.', ur: 'Gallery یا camera استعمال کریں۔ Auto-save صرف تب ہو گا جب final total line high confidence سے detect ہو۔', hi: 'Gallery या camera इस्तेमाल करें। Auto-save तभी होगा जब final total line high confidence से detect हो।');
  String get pickFromGallery => _v(en: 'Gallery', ur: 'گیلری', hi: 'गैलरी');
  String get takePhoto => _v(en: 'Camera', ur: 'کیمرہ', hi: 'कैमरा');
  String get scanning => _v(en: 'Scanning...', ur: 'سکین ہو رہا ہے...', hi: 'स्कैन हो रहा है...');
  String selectedImage(String name) => _v(en: 'Selected image: $name', ur: 'منتخب image: $name', hi: 'चुनी गई image: $name');
  String get ocrNotAvailableOnWeb => _v(en: 'Camera/gallery picking works on web, but ML Kit OCR works on Android/iOS. Run the app on mobile for automatic receipt scanning.', ur: 'Web پر image pick ہو سکتی ہے، لیکن ML Kit OCR Android/iOS پر کام کرتا ہے۔ Automatic receipt scanning کے لیے mobile پر run کریں۔', hi: 'Web पर image pick हो सकती है, लेकिन ML Kit OCR Android/iOS पर काम करता है। Automatic receipt scanning के लिए mobile पर run करें।');
  String get noTextFound => _v(en: 'No readable receipt text found. Try a clearer photo.', ur: 'Readable receipt text نہیں ملا۔ زیادہ clear photo try کریں۔', hi: 'Readable receipt text नहीं मिला। ज्यादा clear photo try करें।');
  String get scannedReviewBeforeSaving => _v(en: 'Receipt scanned. Amount was not confident enough for auto-save, please review.', ur: 'Receipt scan ہو گئی۔ Amount auto-save کے لیے confident نہیں تھا، please review کریں۔', hi: 'Receipt scan हो गई। Amount auto-save के लिए confident नहीं था, please review करें।');
  String get receiptTextFallback => _v(en: 'Manual Receipt Text', ur: 'Manual Receipt Text', hi: 'Manual Receipt Text');
  String get pasteSubtitle => _v(en: 'You can also paste OCR text manually and analyze it.', ur: 'آپ OCR text manually paste کر کے analyze بھی کر سکتے ہیں۔', hi: 'आप OCR text manually paste करके analyze भी कर सकते हैं।');
  String get receiptText => _v(en: 'Receipt Text', ur: 'Receipt Text', hi: 'Receipt Text');
  String get receiptTextHint => _v(en: 'Paste receipt text here. Example: merchant, date, items, total amount...', ur: 'Receipt text یہاں paste کریں۔ مثال: merchant، date، items، total amount...', hi: 'Receipt text यहां paste करें। Example: merchant, date, items, total amount...');
  String get sample => _v(en: 'Sample', ur: 'نمونہ', hi: 'Sample');
  String get reading => _v(en: 'Reading...', ur: 'Reading...', hi: 'Reading...');
  String get analyze => _v(en: 'Analyze', ur: 'Analyze', hi: 'Analyze');
  String get reviewResult => _v(en: 'Review Result', ur: 'Result Review کریں', hi: 'Result Review करें');
  String get exactTotalFound => _v(en: 'Exact total found', ur: 'Exact total ملا', hi: 'Exact total मिला');
  String get needsReview => _v(en: 'Needs review', ur: 'Review چاہیے', hi: 'Review चाहिए');
  String get reviewSubtitle => _v(en: 'The parser avoids random numbers and uses only total/amount-due lines when possible.', ur: 'Parser random numbers نہیں لیتا؛ ممکن ہو تو صرف total/amount-due lines استعمال کرتا ہے۔', hi: 'Parser random numbers नहीं लेता; संभव हो तो केवल total/amount-due lines इस्तेमाल करता है।');
  String amountDetectedFromLine(String line) => _v(en: 'Amount detected from: $line', ur: 'Amount اس line سے detect ہوا: $line', hi: 'Amount इस line से detect हुआ: $line');
  String get amountDetectedFrom => _v(en: 'Amount detected from', ur: 'Amount detected from', hi: 'Amount detected from');
  String get merchantTitle => _v(en: 'Merchant / Title', ur: 'Merchant / Title', hi: 'Merchant / Title');
  String get merchantHint => _v(en: 'e.g. Starbucks, Tesco, Fuel Station', ur: 'مثلاً Starbucks, Tesco, Fuel Station', hi: 'जैसे Starbucks, Tesco, Fuel Station');
  String get totalAmount => _v(en: 'Final Total Amount', ur: 'Final Total Amount', hi: 'Final Total Amount');
  String get amountHint => _v(en: 'e.g. 25.50', ur: 'مثلاً 25.50', hi: 'जैसे 25.50');
  String get currency => _v(en: 'Currency', ur: 'کرنسی', hi: 'Currency');
  String get category => _v(en: 'Category', ur: 'Category', hi: 'Category');
  String get date => _v(en: 'Date', ur: 'تاریخ', hi: 'तारीख');
  String get noteOptional => _v(en: 'Note Optional', ur: 'Note Optional', hi: 'Note Optional');
  String get noteHint => _v(en: 'Receipt details or detected items', ur: 'Receipt details یا detected items', hi: 'Receipt details या detected items');
  String get saveAsExpense => _v(en: 'Save as Expense', ur: 'Expense کے طور پر Save کریں', hi: 'Expense के रूप में Save करें');
  String get currencyMatches => _v(en: 'This receipt currency matches your selected base currency.', ur: 'یہ receipt currency آپ کی selected base currency سے match کرتی ہے۔', hi: 'यह receipt currency आपकी selected base currency से match करती है।');
  String currencyConverted(String currency) => _v(en: 'This receipt will be saved and displayed across the app in $currency.', ur: 'یہ receipt save ہو کر app میں $currency میں display ہو گی۔', hi: 'यह receipt save होकर app में $currency में display होगी।');
  String get pasteReceiptTextFirst => _v(en: 'Paste receipt text first.', ur: 'پہلے receipt text paste کریں۔', hi: 'पहले receipt text paste करें।');
  String get receiptAnalyzed => _v(en: 'Receipt analyzed. Please review before saving.', ur: 'Receipt analyze ہو گئی۔ Save سے پہلے review کریں۔', hi: 'Receipt analyze हो गई। Save से पहले review करें।');
  String get amountNotFoundReview => _v(en: 'Final total was not found confidently. Please enter the amount manually.', ur: 'Final total confidently نہیں ملا۔ Amount manually enter کریں۔', hi: 'Final total confidently नहीं मिला। Amount manually enter करें।');
  String get enterMerchant => _v(en: 'Please enter merchant or title.', ur: 'براہ کرم merchant یا title درج کریں۔', hi: 'कृपया merchant या title दर्ज करें।');
  String get validAmount => _v(en: 'Please enter a valid final total amount.', ur: 'براہ کرم valid final total amount درج کریں۔', hi: 'कृपया valid final total amount दर्ज करें।');
  String get lowConfidenceManualSave => _v(en: 'Auto-save skipped because the final total was not detected confidently.', ur: 'Auto-save skip ہو گیا کیونکہ final total confidently detect نہیں ہوا۔', hi: 'Auto-save skip हो गया क्योंकि final total confidently detect नहीं हुआ।');
  String receiptSaved(String currency) => _v(en: 'Receipt saved as expense in $currency.', ur: 'Receipt $currency میں expense کے طور پر save ہو گئی۔', hi: 'Receipt $currency में expense के रूप में save हो गई।');
  String receiptScannedAndSaved(String currency) => _v(en: 'Receipt scanned and automatically saved as expense in $currency.', ur: 'Receipt scan ہو کر automatically $currency میں expense save ہو گئی۔', hi: 'Receipt scan होकर automatically $currency में expense save हो गई।');
  String parsedFromReceipt(String preview) => _v(en: 'Parsed from receipt: $preview', ur: 'Receipt سے parsed: $preview', hi: 'Receipt से parsed: $preview');

  String categoryName(String value) {
    switch (value) {
      case 'Food':
        return _v(en: 'Food', ur: 'کھانا', hi: 'भोजन');
      case 'Transport':
        return _v(en: 'Transport', ur: 'ٹرانسپورٹ', hi: 'यातायात');
      case 'Shopping':
        return _v(en: 'Shopping', ur: 'Shopping', hi: 'खरीदारी');
      case 'Bills':
        return _v(en: 'Bills', ur: 'بلز', hi: 'बिल');
      case 'Health':
        return _v(en: 'Health', ur: 'صحت', hi: 'स्वास्थ्य');
      case 'Education':
        return _v(en: 'Education', ur: 'تعلیم', hi: 'शिक्षा');
      case 'Entertainment':
        return _v(en: 'Entertainment', ur: 'تفریح', hi: 'मनोरंजन');
      case 'Travel':
        return _v(en: 'Travel', ur: 'سفر', hi: 'यात्रा');
      case 'Other':
      default:
        return _v(en: 'Other', ur: 'دیگر', hi: 'अन्य');
    }
  }
}

class _ReceiptParser {
  static _ReceiptParseResult parse({
    required String text,
    required _ReceiptTexts t,
  }) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final merchant = _detectMerchant(lines);
    final amountResult = _detectFinalTotalAmount(lines);
    final date = _detectDate(text);
    final category = _detectCategory(text);
    final note = _buildNote(lines: lines, t: t);

    return _ReceiptParseResult(
      merchant: merchant,
      amount: amountResult.amount,
      date: date,
      category: category,
      note: note,
      amountSourceLine: amountResult.sourceLine,
      confidence: amountResult.confidence,
      warning: amountResult.warning,
    );
  }

  static String _detectMerchant(List<String> lines) {
    if (lines.isEmpty) return '';

    final blockedWords = [
      'receipt',
      'invoice',
      'date',
      'total',
      'subtotal',
      'sub total',
      'vat',
      'tax',
      'cashier',
      'paid',
      'card',
      'change',
      'balance',
      'qty',
      'quantity',
      'phone',
      'tel',
    ];

    for (final line in lines.take(7)) {
      final lower = line.toLowerCase();
      final isBlocked = blockedWords.any(lower.contains);
      final mostlyNumber = RegExp(r'^[\d\s.,:/#-]+$').hasMatch(line);
      final hasTooManyDigits = RegExp(r'\d').allMatches(line).length >= 4;

      if (!isBlocked && !mostlyNumber && !hasTooManyDigits && line.length >= 3) {
        return _titleCase(line);
      }
    }

    return _titleCase(lines.first);
  }

  static _AmountDetectionResult _detectFinalTotalAmount(List<String> lines) {
    if (lines.isEmpty) {
      return const _AmountDetectionResult(
        amount: 0,
        confidence: 0,
        sourceLine: null,
        warning: null,
      );
    }

    final highPriorityPatterns = [
      RegExp(r'\bgrand\s+total\b', caseSensitive: false),
      RegExp(r'\bnet\s+total\b', caseSensitive: false),
      RegExp(r'\bamount\s+due\b', caseSensitive: false),
      RegExp(r'\btotal\s+due\b', caseSensitive: false),
      RegExp(r'\bbalance\s+due\b', caseSensitive: false),
      RegExp(r'\bamount\s+payable\b', caseSensitive: false),
      RegExp(r'\btotal\s+payable\b', caseSensitive: false),
      RegExp(r'\bpayable\b', caseSensitive: false),
      RegExp(r'\btotal\s+amount\b', caseSensitive: false),
      RegExp(r'\binvoice\s+total\b', caseSensitive: false),
      RegExp(r'\bbill\s+amount\b', caseSensitive: false),
    ];

    final normalTotalPatterns = [
      RegExp(r'(^|\s)total\s*[:=]?', caseSensitive: false),
      RegExp(r'(^|\s)total\s+(rs|pkr|usd|eur|gbp|aed|sar)', caseSensitive: false),
      RegExp(r'(^|\s)(rs|pkr|usd|eur|gbp|aed|sar)\s*total\b', caseSensitive: false),
    ];

    final badKeywords = [
      'subtotal',
      'sub total',
      'tax',
      'vat',
      'gst',
      'discount',
      'change',
      'cash tendered',
      'tendered',
      'cash paid',
      'paid by',
      'card no',
      'authorization',
      'auth',
      'invoice no',
      'receipt no',
      'order no',
      'phone',
      'tel',
    ];

    _AmountDetectionResult? best;

    for (int i = lines.length - 1; i >= 0; i--) {
      final line = lines[i];
      final lower = line.toLowerCase();

      if (badKeywords.any(lower.contains)) continue;

      final highPriority = highPriorityPatterns.any((pattern) => pattern.hasMatch(line));
      final normalPriority = normalTotalPatterns.any((pattern) => pattern.hasMatch(line));

      if (!highPriority && !normalPriority) continue;

      final amountOnLine = _lastOrNull(_extractReceiptAmounts(line));

      if (amountOnLine != null) {
        final confidence = highPriority ? 0.97 : 0.88;
        final candidate = _AmountDetectionResult(
          amount: amountOnLine,
          confidence: confidence,
          sourceLine: line,
          warning: null,
        );

        if (best == null || candidate.confidence > best.confidence) {
          best = candidate;
        }

        if (confidence >= 0.95) return candidate;
      }

      for (int j = i + 1; j <= i + 2 && j < lines.length; j++) {
        final nextLine = lines[j];
        final nextLower = nextLine.toLowerCase();

        if (badKeywords.any(nextLower.contains)) continue;

        final nextAmount = _lastOrNull(_extractReceiptAmounts(nextLine));

        if (nextAmount != null) {
          final confidence = highPriority ? 0.92 : 0.82;
          final candidate = _AmountDetectionResult(
            amount: nextAmount,
            confidence: confidence,
            sourceLine: '$line → $nextLine',
            warning: null,
          );

          if (best == null || candidate.confidence > best.confidence) {
            best = candidate;
          }
        }
      }
    }

    if (best != null) return best;

    final bottomCandidates = <_AmountDetectionResult>[];
    final start = lines.length > 10 ? lines.length - 10 : 0;

    for (int i = start; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.toLowerCase();

      if (badKeywords.any(lower.contains)) continue;
      if (_looksLikeDateOrTime(line)) continue;

      final amounts = _extractReceiptAmounts(line);
      if (amounts.isEmpty) continue;

      for (final amount in amounts) {
        bottomCandidates.add(
          _AmountDetectionResult(
            amount: amount,
            confidence: 0.55,
            sourceLine: line,
            warning: 'Final total keyword was not found. This amount needs manual review.',
          ),
        );
      }
    }

    if (bottomCandidates.isEmpty) {
      return const _AmountDetectionResult(
        amount: 0,
        confidence: 0,
        sourceLine: null,
        warning: 'Final total amount was not found. Please enter it manually.',
      );
    }

    bottomCandidates.sort((a, b) => b.amount.compareTo(a.amount));
    return bottomCandidates.first;
  }

  static List<double> _extractReceiptAmounts(String text) {
    if (_looksLikeDateOrTime(text)) return [];

    final cleaned = text
        .replaceAll(RegExp(r'rs\.?', caseSensitive: false), 'PKR ')
        .replaceAll('₨', 'PKR ')
        .replaceAll('£', 'GBP ')
        .replaceAll('€', 'EUR ')
        .replaceAll('\$', 'USD ');

    final matches = RegExp(
      r'(?:PKR|USD|EUR|GBP|AED|SAR|QR|OMR|BDT|INR)?\s*([0-9]{1,3}(?:[,\s][0-9]{3})+|[0-9]+)(?:\.([0-9]{1,2}))?',
      caseSensitive: false,
    ).allMatches(cleaned);

    final amounts = <double>[];

    for (final match in matches) {
      final whole = match.group(1)?.replaceAll(RegExp(r'[,\s]'), '') ?? '';
      final decimal = match.group(2);
      final raw = decimal == null ? whole : '$whole.$decimal';
      final value = double.tryParse(raw);

      if (value == null || value <= 0) continue;
      if (value > 100000000) continue;
      amounts.add(value);
    }

    return amounts;
  }

  static T? _lastOrNull<T>(List<T> values) {
    if (values.isEmpty) return null;
    return values.last;
  }

  static bool _looksLikeDateOrTime(String text) {
    final trimmed = text.trim();

    if (RegExp(r'\b\d{1,2}[/:.-]\d{1,2}[/:.-]\d{2,4}\b').hasMatch(trimmed)) {
      return true;
    }

    if (RegExp(r'\b\d{1,2}:\d{2}(:\d{2})?\b').hasMatch(trimmed)) {
      return true;
    }

    return false;
  }

  static DateTime? _detectDate(String text) {
    final patterns = [
      RegExp(r'\b(\d{1,2})[\/\-\.](\d{1,2})[\/\-\.](\d{2,4})\b'),
      RegExp(r'\b(\d{4})[\/\-\.](\d{1,2})[\/\-\.](\d{1,2})\b'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match == null) continue;

      try {
        if (match.group(1)!.length == 4) {
          final year = int.parse(match.group(1)!);
          final month = int.parse(match.group(2)!);
          final day = int.parse(match.group(3)!);
          return DateTime(year, month, day);
        }

        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        var year = int.parse(match.group(3)!);

        if (year < 100) year += 2000;
        return DateTime(year, month, day);
      } catch (_) {
        continue;
      }
    }

    return null;
  }

  static String _detectCategory(String text) {
    final lower = text.toLowerCase();

    if (_containsAny(lower, ['restaurant', 'cafe', 'coffee', 'pizza', 'burger', 'food', 'meal', 'kfc', 'mcdonald', 'starbucks', 'tesco', 'grocery', 'supermarket', 'mart', 'bakery'])) return 'Food';
    if (_containsAny(lower, ['fuel', 'petrol', 'diesel', 'uber', 'careem', 'taxi', 'bus', 'train', 'transport', 'parking'])) return 'Transport';
    if (_containsAny(lower, ['electric', 'gas', 'water bill', 'internet', 'phone bill', 'utility', 'bill'])) return 'Bills';
    if (_containsAny(lower, ['pharmacy', 'hospital', 'clinic', 'medicine', 'health'])) return 'Health';
    if (_containsAny(lower, ['school', 'college', 'university', 'course', 'book', 'education'])) return 'Education';
    if (_containsAny(lower, ['cinema', 'movie', 'netflix', 'game', 'entertainment'])) return 'Entertainment';
    if (_containsAny(lower, ['hotel', 'flight', 'airline', 'travel', 'booking'])) return 'Travel';
    if (_containsAny(lower, ['store', 'mall', 'shopping', 'clothes', 'fashion'])) return 'Shopping';

    return 'Other';
  }

  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }

  static String _buildNote({required List<String> lines, required _ReceiptTexts t}) {
    final previewLines = lines.take(10).join(' • ');
    if (previewLines.length <= 260) return t.parsedFromReceipt(previewLines);
    return t.parsedFromReceipt('${previewLines.substring(0, 260)}...');
  }

  static String _titleCase(String value) {
    return value.trim().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      final lower = word.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }).join(' ');
  }
}

class _AmountDetectionResult {
  final double amount;
  final double confidence;
  final String? sourceLine;
  final String? warning;

  const _AmountDetectionResult({
    required this.amount,
    required this.confidence,
    required this.sourceLine,
    required this.warning,
  });
}

class _ReceiptParseResult {
  final String merchant;
  final double amount;
  final DateTime? date;
  final String category;
  final String note;
  final String? amountSourceLine;
  final double confidence;
  final String? warning;

  bool get canAutoSave => amount > 0 && confidence >= 0.80;

  const _ReceiptParseResult({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    required this.note,
    required this.amountSourceLine,
    required this.confidence,
    required this.warning,
  });
}

class _ConversionResult {
  final double convertedAmount;
  final double exchangeRate;

  const _ConversionResult({
    required this.convertedAmount,
    required this.exchangeRate,
  });
}
