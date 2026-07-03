import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_text_field.dart';
import '../../currency/providers/currency_providers.dart';
import '../../profile/data/user_settings_model.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/expense_model.dart';
import '../providers/expense_providers.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final ExpenseModel? existingExpense;

  const AddExpenseScreen({
    super.key,
    this.existingExpense,
  });

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  ExpenseType _selectedType = ExpenseType.expense;
  String _selectedCategory = 'Food';
  String _selectedCurrency = 'PKR';
  DateTime _selectedDate = DateTime.now();

  bool _isLoading = false;
  bool _hasUserChangedCurrency = false;

  static const String _storageBaseCurrency = 'PKR';

  final List<String> _expenseCategories = const [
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

  final List<String> _incomeCategories = const [
    'Salary',
    'Freelance',
    'Business',
    'Gift',
    'Investment',
    'Other',
  ];

  final List<String> _currencies = UserSettingsModel.supportedBaseCurrencies;

  bool get _isEditMode => widget.existingExpense != null;

  List<String> get _activeCategories {
    return _selectedType == ExpenseType.expense
        ? _expenseCategories
        : _incomeCategories;
  }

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

    final existing = widget.existingExpense;

    if (existing != null) {
      _titleController.text = existing.title;
      _amountController.text = existing.amount.toString();
      _noteController.text = existing.note ?? '';

      _selectedType = existing.type;
      _selectedCurrency =
          _currencies.contains(existing.currency) ? existing.currency : 'PKR';
      _selectedDate = existing.date;
      _hasUserChangedCurrency = true;

      final categories = existing.type == ExpenseType.expense
          ? _expenseCategories
          : _incomeCategories;

      _selectedCategory = categories.contains(existing.category)
          ? existing.category
          : categories.first;
    } else {
      final selectedBaseCurrency = ref.read(selectedBaseCurrencyProvider);

      _selectedCurrency = _currencies.contains(selectedBaseCurrency)
          ? selectedBaseCurrency
          : 'PKR';
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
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

  Future<void> _saveExpense(_AddExpenseTexts t) async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final selectedBaseCurrency = ref.read(selectedBaseCurrencyProvider);
    final amount = double.tryParse(_amountController.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.validAmount),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final conversion = await _convertToStorageCurrency(
        amount: amount,
        currency: _selectedCurrency,
      );

      final expense = ExpenseModel(
        id: widget.existingExpense?.id ?? '',
        title: _titleController.text.trim(),
        amount: amount,
        currency: _selectedCurrency,
        baseCurrency: _storageBaseCurrency,
        convertedAmount: conversion.convertedAmount,
        exchangeRate: conversion.exchangeRate,
        category: _selectedCategory,
        type: _selectedType,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        date: _selectedDate,
        createdAt: widget.existingExpense?.createdAt,
        updatedAt: widget.existingExpense?.updatedAt,
      );

      if (_isEditMode) {
        await ref.read(expenseRepositoryProvider).updateExpense(expense);
      } else {
        await ref.read(expenseRepositoryProvider).addExpense(expense);
      }

      ref.invalidate(recentExpensesProvider);
      ref.invalidate(currentMonthExpensesProvider);
      ref.invalidate(currentMonthSummaryProvider);
      ref.invalidate(displayMonthSummaryProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? t.recordUpdated
                : t.recordSaved(selectedBaseCurrency),
          ),
        ),
      );

      if (_isEditMode) {
        Navigator.of(context).pop();
      } else {
        _clearForm(selectedBaseCurrency: selectedBaseCurrency);
      }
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
        _isLoading = false;
      });
    }
  }

  Future<_ConversionResult> _convertToStorageCurrency({
    required double amount,
    required String currency,
  }) async {
    if (currency == _storageBaseCurrency) {
      return _ConversionResult(
        convertedAmount: amount,
        exchangeRate: 1,
      );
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

  void _clearForm({
    required String selectedBaseCurrency,
  }) {
    _titleController.clear();
    _amountController.clear();
    _noteController.clear();

    setState(() {
      _selectedType = ExpenseType.expense;
      _selectedCategory = 'Food';
      _selectedCurrency = _currencies.contains(selectedBaseCurrency)
          ? selectedBaseCurrency
          : 'PKR';
      _selectedDate = DateTime.now();
      _hasUserChangedCurrency = false;
    });
  }

  void _onTypeChanged(ExpenseType type) {
    setState(() {
      _selectedType = type;
      _selectedCategory = type == ExpenseType.expense
          ? _expenseCategories.first
          : _incomeCategories.first;
    });
  }

  String _formattedDate() {
    final day = _selectedDate.day.toString().padLeft(2, '0');
    final month = _selectedDate.month.toString().padLeft(2, '0');
    final year = _selectedDate.year.toString();

    return '$day/$month/$year';
  }

  @override
  Widget build(BuildContext context) {
    final selectedBaseCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _AddExpenseTexts(languageCode);

    ref.listen<String>(
      selectedBaseCurrencyProvider,
      (previous, next) {
        if (_isEditMode) return;
        if (_hasUserChangedCurrency) return;
        if (!_currencies.contains(next)) return;

        setState(() {
          _selectedCurrency = next;
        });
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? t.editRecord : t.addRecord),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 760,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AddExpenseHeroCard(
                                isEditMode: _isEditMode,
                                selectedType: _selectedType,
                                selectedCurrency: _selectedCurrency,
                                selectedBaseCurrency: selectedBaseCurrency,
                                t: t,
                              ),

                              const SizedBox(height: 18),

                              _AddExpenseFormCard(
                                formKey: _formKey,
                                titleController: _titleController,
                                amountController: _amountController,
                                noteController: _noteController,
                                selectedType: _selectedType,
                                selectedCategory: _selectedCategory,
                                selectedCurrency: _selectedCurrency,
                                selectedDateLabel: _formattedDate(),
                                activeCategories: _activeCategories,
                                currencies: _currencies,
                                selectedBaseCurrency: selectedBaseCurrency,
                                isLoading: _isLoading,
                                isEditMode: _isEditMode,
                                onTypeChanged: _onTypeChanged,
                                onCategoryChanged: (value) {
                                  setState(() {
                                    _selectedCategory = value;
                                  });
                                },
                                onCurrencyChanged: (value) {
                                  setState(() {
                                    _selectedCurrency = value;
                                    _hasUserChangedCurrency = true;
                                  });
                                },
                                onPickDate: _pickDate,
                                onSave: () => _saveExpense(t),
                                t: t,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AddExpenseHeroCard extends StatelessWidget {
  final bool isEditMode;
  final ExpenseType selectedType;
  final String selectedCurrency;
  final String selectedBaseCurrency;
  final _AddExpenseTexts t;

  const _AddExpenseHeroCard({
    required this.isEditMode,
    required this.selectedType,
    required this.selectedCurrency,
    required this.selectedBaseCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = selectedType == ExpenseType.expense;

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
      child: Row(
        children: [
          Container(
            height: 62,
            width: 62,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withOpacity(0.28),
              ),
            ),
            child: Icon(
              isExpense
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditMode ? t.updateYourRecord : t.whatRecord,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.totalsMessage(selectedBaseCurrency),
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroChip(
                      icon: isExpense
                          ? Icons.remove_circle_outline_rounded
                          : Icons.add_circle_outline_rounded,
                      label: isExpense ? t.expense : t.income,
                    ),
                    _HeroChip(
                      icon: Icons.currency_exchange_rounded,
                      label: selectedCurrency,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroChip({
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
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddExpenseFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController amountController;
  final TextEditingController noteController;
  final ExpenseType selectedType;
  final String selectedCategory;
  final String selectedCurrency;
  final String selectedDateLabel;
  final List<String> activeCategories;
  final List<String> currencies;
  final String selectedBaseCurrency;
  final bool isLoading;
  final bool isEditMode;
  final ValueChanged<ExpenseType> onTypeChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onCurrencyChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSave;
  final _AddExpenseTexts t;

  const _AddExpenseFormCard({
    required this.formKey,
    required this.titleController,
    required this.amountController,
    required this.noteController,
    required this.selectedType,
    required this.selectedCategory,
    required this.selectedCurrency,
    required this.selectedDateLabel,
    required this.activeCategories,
    required this.currencies,
    required this.selectedBaseCurrency,
    required this.isLoading,
    required this.isEditMode,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.onCurrencyChanged,
    required this.onPickDate,
    required this.onSave,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.06,
            ),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(
              title: isEditMode ? t.editRecord : t.addRecord,
              subtitle: selectedCurrency == selectedBaseCurrency
                  ? t.currencyMatches
                  : t.currencyConverted(selectedBaseCurrency),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ExpenseType>(
                segments: [
                  ButtonSegment(
                    value: ExpenseType.expense,
                    label: Text(t.expense),
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                  ButtonSegment(
                    value: ExpenseType.income,
                    label: Text(t.income),
                    icon: const Icon(Icons.arrow_downward_rounded),
                  ),
                ],
                selected: {selectedType},
                onSelectionChanged: isLoading
                    ? null
                    : (value) => onTypeChanged(value.first),
              ),
            ),

            const SizedBox(height: 22),

            CustomTextField(
              controller: titleController,
              labelText: t.title,
              hintText: t.titleHint,
              prefixIcon: Icons.edit_note_rounded,
              validator: (value) {
                return Validators.requiredField(value, t.title);
              },
            ),

            const SizedBox(height: 16),

            CustomTextField(
              controller: amountController,
              labelText: t.amount,
              hintText: t.amountHint,
              prefixIcon: Icons.payments_outlined,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                return Validators.requiredField(value, t.amount);
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                labelText: t.category,
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: activeCategories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(t.categoryName(category)),
                );
              }).toList(),
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value == null) return;
                      onCategoryChanged(value);
                    },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: selectedCurrency,
              decoration: InputDecoration(
                labelText: t.recordCurrency,
                prefixIcon: const Icon(Icons.currency_exchange_rounded),
              ),
              items: currencies.map((currency) {
                return DropdownMenuItem(
                  value: currency,
                  child: Text(currency),
                );
              }).toList(),
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value == null) return;
                      onCurrencyChanged(value);
                    },
            ),

            const SizedBox(height: 14),

            _CurrencyInfoCard(
              selectedCurrency: selectedCurrency,
              selectedBaseCurrency: selectedBaseCurrency,
              t: t,
            ),

            const SizedBox(height: 16),

            InkWell(
              onTap: isLoading ? null : onPickDate,
              borderRadius: BorderRadius.circular(18),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: t.date,
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedDateLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: noteController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: t.noteOptional,
                hintText: t.noteHint,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),

            const SizedBox(height: 24),

            CustomButton(
              text: isEditMode ? t.updateRecord : t.saveRecord,
              isLoading: isLoading,
              onPressed: onSave,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: colorScheme.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.receipt_long_rounded,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurrencyInfoCard extends StatelessWidget {
  final String selectedCurrency;
  final String selectedBaseCurrency;
  final _AddExpenseTexts t;

  const _CurrencyInfoCard({
    required this.selectedCurrency,
    required this.selectedBaseCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final matches = selectedCurrency == selectedBaseCurrency;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: matches
            ? const Color(0xFF16A34A).withOpacity(0.09)
            : colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: matches
              ? const Color(0xFF16A34A).withOpacity(0.16)
              : colorScheme.primary.withOpacity(0.16),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            matches
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            color: matches ? const Color(0xFF16A34A) : colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              matches
                  ? t.currencyMatches
                  : t.currencyConverted(selectedBaseCurrency),
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversionResult {
  final double convertedAmount;
  final double exchangeRate;

  const _ConversionResult({
    required this.convertedAmount,
    required this.exchangeRate,
  });
}

class _AddExpenseTexts {
  final String code;

  const _AddExpenseTexts(this.code);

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

  String get addRecord => _v(
        en: 'Add Record',
        ur: 'ریکارڈ شامل کریں',
        ar: 'إضافة سجل',
        fa: 'افزودن رکورد',
        de: 'Eintrag hinzufügen',
        zh: '添加记录',
        fr: 'Ajouter un enregistrement',
        es: 'Añadir registro',
        tr: 'Kayıt Ekle',
        hi: 'रिकॉर्ड जोड़ें',
      );

  String get editRecord => _v(
        en: 'Edit Record',
        ur: 'ریکارڈ ایڈٹ کریں',
        ar: 'تعديل السجل',
        fa: 'ویرایش رکورد',
        de: 'Eintrag bearbeiten',
        zh: '编辑记录',
        fr: 'Modifier l’enregistrement',
        es: 'Editar registro',
        tr: 'Kaydı Düzenle',
        hi: 'रिकॉर्ड एडिट करें',
      );

  String get updateYourRecord => _v(
        en: 'Update your record',
        ur: 'اپنا ریکارڈ اپڈیٹ کریں',
        ar: 'حدّث سجلك',
        fa: 'رکورد خود را به‌روزرسانی کنید',
        de: 'Eintrag aktualisieren',
        zh: '更新你的记录',
        fr: 'Mettez à jour votre enregistrement',
        es: 'Actualiza tu registro',
        tr: 'Kaydınızı güncelleyin',
        hi: 'अपना रिकॉर्ड अपडेट करें',
      );

  String get whatRecord => _v(
        en: 'What would you like to record?',
        ur: 'آپ کیا ریکارڈ کرنا چاہتے ہیں؟',
        ar: 'ماذا تريد أن تسجل؟',
        fa: 'چه چیزی را می‌خواهید ثبت کنید؟',
        de: 'Was möchten Sie erfassen?',
        zh: '你想记录什么？',
        fr: 'Que souhaitez-vous enregistrer ?',
        es: '¿Qué quieres registrar?',
        tr: 'Ne kaydetmek istersiniz?',
        hi: 'आप क्या रिकॉर्ड करना चाहते हैं?',
      );

  String totalsMessage(String currency) {
    return _v(
      en:
          'Your dashboard, analytics, budget, and history will display totals in $currency.',
      ur:
          'آپ کا dashboard، analytics، budget اور history totals کو $currency میں دکھائیں گے۔',
      ar:
          'ستعرض لوحة التحكم والتحليلات والميزانية والسجل الإجماليات بعملة $currency.',
      fa:
          'داشبورد، تحلیل‌ها، بودجه و تاریخچه، مجموع‌ها را با $currency نمایش می‌دهند.',
      de:
          'Dashboard, Analysen, Budget und Verlauf zeigen Summen in $currency an.',
      zh: '仪表板、分析、预算和历史记录将以 $currency 显示总额。',
      fr:
          'Le tableau de bord, les analyses, le budget et l’historique afficheront les totaux en $currency.',
      es:
          'El panel, analíticas, presupuesto e historial mostrarán totales en $currency.',
      tr:
          'Panel, analizler, bütçe ve geçmiş toplamları $currency olarak gösterecek.',
      hi:
          'Dashboard, analytics, budget और history totals को $currency में दिखाएंगे।',
    );
  }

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

  String get title => _v(
        en: 'Title',
        ur: 'عنوان',
        ar: 'العنوان',
        fa: 'عنوان',
        de: 'Titel',
        zh: '标题',
        fr: 'Titre',
        es: 'Título',
        tr: 'Başlık',
        hi: 'शीर्षक',
      );

  String get titleHint => _v(
        en: 'e.g. Lunch, Salary, Fuel',
        ur: 'مثلاً Lunch, Salary, Fuel',
        ar: 'مثال: غداء، راتب، وقود',
        fa: 'مثلاً ناهار، حقوق، سوخت',
        de: 'z. B. Mittagessen, Gehalt, Kraftstoff',
        zh: '例如：午餐、工资、燃油',
        fr: 'ex. Déjeuner, Salaire, Carburant',
        es: 'ej. Almuerzo, Salario, Combustible',
        tr: 'örn. Öğle yemeği, Maaş, Yakıt',
        hi: 'जैसे Lunch, Salary, Fuel',
      );

  String get amount => _v(
        en: 'Amount',
        ur: 'رقم',
        ar: 'المبلغ',
        fa: 'مبلغ',
        de: 'Betrag',
        zh: '金额',
        fr: 'Montant',
        es: 'Importe',
        tr: 'Tutar',
        hi: 'राशि',
      );

  String get amountHint => _v(
        en: 'e.g. 1500',
        ur: 'مثلاً 1500',
        ar: 'مثال: 1500',
        fa: 'مثلاً 1500',
        de: 'z. B. 1500',
        zh: '例如 1500',
        fr: 'ex. 1500',
        es: 'ej. 1500',
        tr: 'örn. 1500',
        hi: 'जैसे 1500',
      );

  String get category => _v(
        en: 'Category',
        ur: 'کیٹیگری',
        ar: 'الفئة',
        fa: 'دسته',
        de: 'Kategorie',
        zh: '类别',
        fr: 'Catégorie',
        es: 'Categoría',
        tr: 'Kategori',
        hi: 'कैटेगरी',
      );

  String get recordCurrency => _v(
        en: 'Record Currency',
        ur: 'ریکارڈ کرنسی',
        ar: 'عملة السجل',
        fa: 'ارز رکورد',
        de: 'Eintragswährung',
        zh: '记录货币',
        fr: 'Devise de l’enregistrement',
        es: 'Moneda del registro',
        tr: 'Kayıt Para Birimi',
        hi: 'रिकॉर्ड करेंसी',
      );

  String get currencyMatches => _v(
        en: 'This record currency matches your selected base currency.',
        ur: 'یہ record currency آپ کی selected base currency سے match کرتی ہے۔',
        ar: 'عملة هذا السجل تطابق عملتك الأساسية المحددة.',
        fa: 'ارز این رکورد با ارز پایه انتخابی شما مطابقت دارد.',
        de:
            'Diese Eintragswährung entspricht Ihrer ausgewählten Basiswährung.',
        zh: '此记录货币与你选择的基础货币一致。',
        fr:
            'La devise de cet enregistrement correspond à votre devise de base.',
        es: 'La moneda de este registro coincide con tu moneda base.',
        tr: 'Bu kayıt para birimi seçili temel para biriminizle eşleşiyor.',
        hi: 'यह record currency आपकी selected base currency से match करती है।',
      );

  String currencyConverted(String currency) {
    return _v(
      en:
          'This record will be converted automatically and shown in $currency across the app.',
      ur:
          'یہ record automatically convert ہو کر پوری app میں $currency میں دکھایا جائے گا۔',
      ar:
          'سيتم تحويل هذا السجل تلقائياً وعرضه بعملة $currency في التطبيق.',
      fa:
          'این رکورد به‌صورت خودکار تبدیل شده و در برنامه با $currency نمایش داده می‌شود.',
      de:
          'Dieser Eintrag wird automatisch umgerechnet und in $currency angezeigt.',
      zh: '此记录将自动转换，并在应用中以 $currency 显示。',
      fr:
          'Cet enregistrement sera converti automatiquement et affiché en $currency.',
      es:
          'Este registro se convertirá automáticamente y se mostrará en $currency.',
      tr:
          'Bu kayıt otomatik dönüştürülecek ve uygulamada $currency olarak gösterilecek.',
      hi:
          'यह record automatically convert होकर पूरी app में $currency में दिखेगा।',
    );
  }

  String get date => _v(
        en: 'Date',
        ur: 'تاریخ',
        ar: 'التاريخ',
        fa: 'تاریخ',
        de: 'Datum',
        zh: '日期',
        fr: 'Date',
        es: 'Fecha',
        tr: 'Tarih',
        hi: 'तारीख',
      );

  String get noteOptional => _v(
        en: 'Note Optional',
        ur: 'نوٹ optional',
        ar: 'ملاحظة اختيارية',
        fa: 'یادداشت اختیاری',
        de: 'Notiz optional',
        zh: '备注（可选）',
        fr: 'Note facultative',
        es: 'Nota opcional',
        tr: 'Not isteğe bağlı',
        hi: 'नोट optional',
      );

  String get noteHint => _v(
        en: 'Add details about this record',
        ur: 'اس record کی details شامل کریں',
        ar: 'أضف تفاصيل حول هذا السجل',
        fa: 'جزئیات این رکورد را اضافه کنید',
        de: 'Details zu diesem Eintrag hinzufügen',
        zh: '添加此记录的详情',
        fr: 'Ajoutez des détails sur cet enregistrement',
        es: 'Añade detalles sobre este registro',
        tr: 'Bu kayıt hakkında detay ekleyin',
        hi: 'इस record की details जोड़ें',
      );

  String get updateRecord => _v(
        en: 'Update Record',
        ur: 'ریکارڈ اپڈیٹ کریں',
        ar: 'تحديث السجل',
        fa: 'به‌روزرسانی رکورد',
        de: 'Eintrag aktualisieren',
        zh: '更新记录',
        fr: 'Mettre à jour',
        es: 'Actualizar registro',
        tr: 'Kaydı Güncelle',
        hi: 'रिकॉर्ड अपडेट करें',
      );

  String get saveRecord => _v(
        en: 'Save Record',
        ur: 'ریکارڈ محفوظ کریں',
        ar: 'حفظ السجل',
        fa: 'ذخیره رکورد',
        de: 'Eintrag speichern',
        zh: '保存记录',
        fr: 'Enregistrer',
        es: 'Guardar registro',
        tr: 'Kaydı Kaydet',
        hi: 'रिकॉर्ड सेव करें',
      );

  String get validAmount => _v(
        en: 'Please enter a valid amount.',
        ur: 'براہ کرم درست رقم درج کریں۔',
        ar: 'يرجى إدخال مبلغ صالح.',
        fa: 'لطفاً مبلغ معتبر وارد کنید.',
        de: 'Bitte geben Sie einen gültigen Betrag ein.',
        zh: '请输入有效金额。',
        fr: 'Veuillez saisir un montant valide.',
        es: 'Introduce un importe válido.',
        tr: 'Lütfen geçerli bir tutar girin.',
        hi: 'कृपया सही राशि दर्ज करें।',
      );

  String get recordUpdated => _v(
        en: 'Record updated successfully.',
        ur: 'Record کامیابی سے update ہو گیا۔',
        ar: 'تم تحديث السجل بنجاح.',
        fa: 'رکورد با موفقیت به‌روزرسانی شد.',
        de: 'Eintrag erfolgreich aktualisiert.',
        zh: '记录已成功更新。',
        fr: 'Enregistrement mis à jour.',
        es: 'Registro actualizado correctamente.',
        tr: 'Kayıt başarıyla güncellendi.',
        hi: 'Record सफलतापूर्वक update हो गया।',
      );

  String recordSaved(String currency) {
    return _v(
      en: 'Record saved successfully. Totals will display in $currency.',
      ur: 'Record کامیابی سے save ہو گیا۔ Totals $currency میں دکھیں گے۔',
      ar: 'تم حفظ السجل بنجاح. ستظهر الإجماليات بعملة $currency.',
      fa: 'رکورد با موفقیت ذخیره شد. مجموع‌ها با $currency نمایش داده می‌شوند.',
      de: 'Eintrag gespeichert. Summen werden in $currency angezeigt.',
      zh: '记录已保存。总额将以 $currency 显示。',
      fr: 'Enregistrement sauvegardé. Les totaux seront en $currency.',
      es: 'Registro guardado. Los totales se mostrarán en $currency.',
      tr: 'Kayıt kaydedildi. Toplamlar $currency olarak gösterilecek.',
      hi: 'Record save हो गया। Totals $currency में दिखेंगे।',
    );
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