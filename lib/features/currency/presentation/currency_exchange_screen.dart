import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/custom_button.dart';
import '../data/exchange_rate_model.dart';
import '../providers/currency_providers.dart';

class CurrencyExchangeScreen extends ConsumerStatefulWidget {
  const CurrencyExchangeScreen({super.key});

  @override
  ConsumerState<CurrencyExchangeScreen> createState() =>
      _CurrencyExchangeScreenState();
}

class _CurrencyExchangeScreenState extends ConsumerState<CurrencyExchangeScreen>
    with SingleTickerProviderStateMixin {
  final _amountController = TextEditingController(text: '1');

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  String _baseCurrency = 'USD';
  String _targetCurrency = 'PKR';

  bool _isLoadingRate = false;
  String? _rateError;
  ExchangeRateModel? _exchangeRate;

  final List<_CurrencyPair> _quickPairs = const [
    _CurrencyPair(base: 'USD', target: 'PKR'),
    _CurrencyPair(base: 'EUR', target: 'PKR'),
    _CurrencyPair(base: 'GBP', target: 'PKR'),
    _CurrencyPair(base: 'AED', target: 'PKR'),
    _CurrencyPair(base: 'SAR', target: 'PKR'),
    _CurrencyPair(base: 'PKR', target: 'USD'),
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

    Future.microtask(() {
      _fetchRate();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  double _getAmount() {
    final amount = double.tryParse(_amountController.text.trim());

    if (amount == null || amount <= 0) {
      return 1;
    }

    return amount;
  }

  Future<void> _fetchRate() async {
    final amount = _getAmount();

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoadingRate = true;
      _rateError = null;
    });

    try {
      final exchange = await ref.read(currencyRepositoryProvider).getExchangeRate(
            baseCurrency: _baseCurrency,
            targetCurrency: _targetCurrency,
            amount: amount,
          );

      if (!mounted) return;

      setState(() {
        _exchangeRate = exchange;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _rateError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (!mounted) return;

      setState(() {
        _isLoadingRate = false;
      });
    }
  }

  void _swapCurrencies() {
    setState(() {
      final oldBase = _baseCurrency;
      _baseCurrency = _targetCurrency;
      _targetCurrency = oldBase;
    });

    _fetchRate();
  }

  void _applyQuickPair(_CurrencyPair pair) {
    setState(() {
      _baseCurrency = pair.base;
      _targetCurrency = pair.target;
    });

    _fetchRate();
  }

  void _changeBaseCurrency(String value) {
    setState(() {
      _baseCurrency = value;
    });

    _fetchRate();
  }

  void _changeTargetCurrency(String value) {
    setState(() {
      _targetCurrency = value;
    });

    _fetchRate();
  }

  @override
  Widget build(BuildContext context) {
    final currenciesAsync = ref.watch(supportedCurrenciesProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _CurrencyTexts(languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.currencyRates),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(supportedCurrenciesProvider);
            await _fetchRate();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                          _HeaderCard(
                            baseCurrency: _baseCurrency,
                            targetCurrency: _targetCurrency,
                            liveRateText: t.liveCurrencyRate,
                          ),

                          const SizedBox(height: 16),

                          _CurrencyConverterCard(
                            amountController: _amountController,
                            currenciesAsync: currenciesAsync,
                            baseCurrency: _baseCurrency,
                            targetCurrency: _targetCurrency,
                            isLoadingRate: _isLoadingRate,
                            onConvert: _fetchRate,
                            onSwap: _swapCurrencies,
                            onBaseChanged: _changeBaseCurrency,
                            onTargetChanged: _changeTargetCurrency,
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          if (_isLoadingRate)
                            _RateLoadingCard(
                              message: t.fetchingLatestRate,
                            )
                          else if (_rateError != null)
                            _RateErrorCard(
                              message: _rateError!,
                            )
                          else if (_exchangeRate != null)
                            _RateResultCard(
                              exchange: _exchangeRate!,
                              t: t,
                            )
                          else
                            _RateEmptyCard(
                              message: t.emptyRateMessage,
                            ),

                          const SizedBox(height: 16),

                          _QuickPairsCard(
                            pairs: _quickPairs,
                            baseCurrency: _baseCurrency,
                            targetCurrency: _targetCurrency,
                            isLoading: _isLoadingRate,
                            onPairSelected: _applyQuickPair,
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _ExchangeNoteCard(
                            note: t.exchangeNote,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String baseCurrency;
  final String targetCurrency;
  final String liveRateText;

  const _HeaderCard({
    required this.baseCurrency,
    required this.targetCurrency,
    required this.liveRateText,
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
                  Icons.currency_exchange_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      liveRateText,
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
                        '$baseCurrency → $targetCurrency',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _HeaderChip(
                          icon: Icons.public_rounded,
                          label: baseCurrency,
                        ),
                        _HeaderChip(
                          icon: Icons.trending_flat_rounded,
                          label: targetCurrency,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({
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

class _CurrencyConverterCard extends StatelessWidget {
  final TextEditingController amountController;
  final AsyncValue<List<String>> currenciesAsync;
  final String baseCurrency;
  final String targetCurrency;
  final bool isLoadingRate;
  final VoidCallback onConvert;
  final VoidCallback onSwap;
  final ValueChanged<String> onBaseChanged;
  final ValueChanged<String> onTargetChanged;
  final _CurrencyTexts t;

  const _CurrencyConverterCard({
    required this.amountController,
    required this.currenciesAsync,
    required this.baseCurrency,
    required this.targetCurrency,
    required this.isLoadingRate,
    required this.onConvert,
    required this.onSwap,
    required this.onBaseChanged,
    required this.onTargetChanged,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.calculate_rounded,
            title: t.convertCurrency,
            subtitle: t.convertCurrencySubtitle,
          ),

          const SizedBox(height: 22),

          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            onSubmitted: (_) => onConvert(),
            decoration: InputDecoration(
              labelText: t.amount,
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
          ),

          const SizedBox(height: 16),

          currenciesAsync.when(
            loading: () => const _CurrencyLoadingBox(),
            error: (error, _) => _CurrencyErrorBox(
              message: error.toString(),
            ),
            data: (currencies) {
              if (currencies.isEmpty) {
                return _CurrencyErrorBox(
                  message: t.noCurrenciesAvailable,
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 640;

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: _CurrencyDropdown(
                            label: t.from,
                            value: baseCurrency,
                            currencies: currencies,
                            onChanged: (value) {
                              if (value == null) return;
                              onBaseChanged(value);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: IconButton.filledTonal(
                            onPressed: isLoadingRate ? null : onSwap,
                            icon: const Icon(
                              Icons.swap_horiz_rounded,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CurrencyDropdown(
                            label: t.to,
                            value: targetCurrency,
                            currencies: currencies,
                            onChanged: (value) {
                              if (value == null) return;
                              onTargetChanged(value);
                            },
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      _CurrencyDropdown(
                        label: t.from,
                        value: baseCurrency,
                        currencies: currencies,
                        onChanged: (value) {
                          if (value == null) return;
                          onBaseChanged(value);
                        },
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: IconButton.filledTonal(
                          onPressed: isLoadingRate ? null : onSwap,
                          icon: const Icon(
                            Icons.swap_vert_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _CurrencyDropdown(
                        label: t.to,
                        value: targetCurrency,
                        currencies: currencies,
                        onChanged: (value) {
                          if (value == null) return;
                          onTargetChanged(value);
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),

          const SizedBox(height: 22),

          CustomButton(
            text: isLoadingRate ? t.converting : t.convert,
            isLoading: isLoadingRate,
            onPressed: onConvert,
          ),
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _CardHeader({
    required this.icon,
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
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: colorScheme.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            icon,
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
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurrencyDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> currencies;
  final ValueChanged<String?> onChanged;

  const _CurrencyDropdown({
    required this.label,
    required this.value,
    required this.currencies,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = currencies.contains(value) ? value : currencies.first;

    return DropdownButtonFormField<String>(
      value: safeValue,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.public_rounded),
      ),
      items: currencies.map((currency) {
        return DropdownMenuItem(
          value: currency,
          child: Text(currency),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

class _RateResultCard extends StatelessWidget {
  final ExchangeRateModel exchange;
  final _CurrencyTexts t;

  const _RateResultCard({
    required this.exchange,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.trending_up_rounded,
            title: t.result,
            subtitle:
                '1 ${exchange.baseCurrency} = ${exchange.rate.toStringAsFixed(4)} ${exchange.targetCurrency}',
          ),

          const SizedBox(height: 22),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary.withOpacity(0.12),
                  const Color(0xFF14B8A6).withOpacity(0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: colorScheme.primary.withOpacity(0.14),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${CurrencyFormatter.format(
                    exchange.amount,
                    symbol: exchange.baseCurrency,
                  )} ${t.equals}',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    CurrencyFormatter.format(
                      exchange.convertedAmount,
                      symbol: exchange.targetCurrency,
                    ),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.9,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colorScheme.primary.withOpacity(0.12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.show_chart_rounded,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '1 ${exchange.baseCurrency} = ${exchange.rate.toStringAsFixed(4)} ${exchange.targetCurrency}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          Text(
            '${t.fetchedAt} ${_formatTime(exchange.fetchedAt)}',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }
}

class _RateLoadingCard extends StatelessWidget {
  final String message;

  const _RateLoadingCard({
    required this.message,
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
          Expanded(
            child: Text(
              message,
              style: TextStyle(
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

class _RateErrorCard extends StatelessWidget {
  final String message;

  const _RateErrorCard({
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
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateEmptyCard extends StatelessWidget {
  final String message;

  const _RateEmptyCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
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

class _CurrencyLoadingBox extends StatelessWidget {
  const _CurrencyLoadingBox();

  @override
  Widget build(BuildContext context) {
    return const LinearProgressIndicator(minHeight: 3);
  }
}

class _CurrencyErrorBox extends StatelessWidget {
  final String message;

  const _CurrencyErrorBox({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      message.replaceFirst('Exception: ', ''),
      style: const TextStyle(
        color: Color(0xFFEF4444),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _QuickPairsCard extends StatelessWidget {
  final List<_CurrencyPair> pairs;
  final String baseCurrency;
  final String targetCurrency;
  final bool isLoading;
  final ValueChanged<_CurrencyPair> onPairSelected;
  final _CurrencyTexts t;

  const _QuickPairsCard({
    required this.pairs,
    required this.baseCurrency,
    required this.targetCurrency,
    required this.isLoading,
    required this.onPairSelected,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.bolt_rounded,
            title: t.quickPairs,
            subtitle: t.liveCurrencyRate,
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: pairs.map((pair) {
              final isSelected =
                  baseCurrency == pair.base && targetCurrency == pair.target;

              return ChoiceChip(
                selected: isSelected,
                label: Text('${pair.base} → ${pair.target}'),
                onSelected: isLoading ? null : (_) => onPairSelected(pair),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ExchangeNoteCard extends StatelessWidget {
  final String note;

  const _ExchangeNoteCard({
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              note,
              style: TextStyle(
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyPair {
  final String base;
  final String target;

  const _CurrencyPair({
    required this.base,
    required this.target,
  });
}

class _CurrencyTexts {
  final String code;

  const _CurrencyTexts(this.code);

  String get currencyRates {
    switch (code) {
      case 'ur':
        return 'کرنسی ریٹس';
      case 'ar':
        return 'أسعار العملات';
      case 'fa':
        return 'نرخ ارز';
      case 'de':
        return 'Währungskurse';
      case 'zh':
        return '货币汇率';
      case 'fr':
        return 'Taux de change';
      case 'es':
        return 'Tipos de cambio';
      case 'tr':
        return 'Döviz Kurları';
      case 'hi':
        return 'मुद्रा दरें';
      case 'en':
      default:
        return 'Currency Rates';
    }
  }

  String get liveCurrencyRate {
    switch (code) {
      case 'ur':
        return 'لائیو کرنسی ریٹ';
      case 'ar':
        return 'سعر العملة المباشر';
      case 'fa':
        return 'نرخ زنده ارز';
      case 'de':
        return 'Live-Währungskurs';
      case 'zh':
        return '实时汇率';
      case 'fr':
        return 'Taux de change en direct';
      case 'es':
        return 'Tipo de cambio en vivo';
      case 'tr':
        return 'Canlı Döviz Kuru';
      case 'hi':
        return 'लाइव मुद्रा दर';
      case 'en':
      default:
        return 'Live Currency Rate';
    }
  }

  String get convertCurrency {
    switch (code) {
      case 'ur':
        return 'کرنسی تبدیل کریں';
      case 'ar':
        return 'تحويل العملة';
      case 'fa':
        return 'تبدیل ارز';
      case 'de':
        return 'Währung umrechnen';
      case 'zh':
        return '货币转换';
      case 'fr':
        return 'Convertir la devise';
      case 'es':
        return 'Convertir moneda';
      case 'tr':
        return 'Para Birimi Çevir';
      case 'hi':
        return 'मुद्रा बदलें';
      case 'en':
      default:
        return 'Convert Currency';
    }
  }

  String get convertCurrencySubtitle {
    switch (code) {
      case 'ur':
        return 'موجودہ ایکسچینج ریٹس چیک کریں اور رقم فوراً تبدیل کریں۔';
      case 'ar':
        return 'تحقق من أسعار الصرف الحالية وحوّل المبالغ فوراً.';
      case 'fa':
        return 'نرخ‌های فعلی ارز را بررسی کرده و مبالغ را فوراً تبدیل کنید.';
      case 'de':
        return 'Prüfen Sie aktuelle Wechselkurse und rechnen Sie Beträge sofort um.';
      case 'zh':
        return '查看当前汇率并即时转换金额。';
      case 'fr':
        return 'Vérifiez les taux actuels et convertissez les montants instantanément.';
      case 'es':
        return 'Consulta los tipos de cambio actuales y convierte importes al instante.';
      case 'tr':
        return 'Güncel kurları kontrol edin ve tutarları anında çevirin.';
      case 'hi':
        return 'वर्तमान विनिमय दरें देखें और राशि तुरंत बदलें।';
      case 'en':
      default:
        return 'Check current exchange rates and convert amounts instantly.';
    }
  }

  String get amount {
    switch (code) {
      case 'ur':
        return 'رقم';
      case 'ar':
        return 'المبلغ';
      case 'fa':
        return 'مبلغ';
      case 'de':
        return 'Betrag';
      case 'zh':
        return '金额';
      case 'fr':
        return 'Montant';
      case 'es':
        return 'Importe';
      case 'tr':
        return 'Tutar';
      case 'hi':
        return 'राशि';
      case 'en':
      default:
        return 'Amount';
    }
  }

  String get from {
    switch (code) {
      case 'ur':
        return 'سے';
      case 'ar':
        return 'من';
      case 'fa':
        return 'از';
      case 'de':
        return 'Von';
      case 'zh':
        return '从';
      case 'fr':
        return 'De';
      case 'es':
        return 'De';
      case 'tr':
        return 'Kimden';
      case 'hi':
        return 'से';
      case 'en':
      default:
        return 'From';
    }
  }

  String get to {
    switch (code) {
      case 'ur':
        return 'تک';
      case 'ar':
        return 'إلى';
      case 'fa':
        return 'به';
      case 'de':
        return 'Nach';
      case 'zh':
        return '到';
      case 'fr':
        return 'À';
      case 'es':
        return 'A';
      case 'tr':
        return 'Kime';
      case 'hi':
        return 'तक';
      case 'en':
      default:
        return 'To';
    }
  }

  String get convert {
    switch (code) {
      case 'ur':
        return 'تبدیل کریں';
      case 'ar':
        return 'تحويل';
      case 'fa':
        return 'تبدیل';
      case 'de':
        return 'Umrechnen';
      case 'zh':
        return '转换';
      case 'fr':
        return 'Convertir';
      case 'es':
        return 'Convertir';
      case 'tr':
        return 'Çevir';
      case 'hi':
        return 'बदलें';
      case 'en':
      default:
        return 'Convert';
    }
  }

  String get converting {
    switch (code) {
      case 'ur':
        return 'تبدیل ہو رہا ہے...';
      case 'ar':
        return 'جارٍ التحويل...';
      case 'fa':
        return 'در حال تبدیل...';
      case 'de':
        return 'Wird umgerechnet...';
      case 'zh':
        return '正在转换...';
      case 'fr':
        return 'Conversion...';
      case 'es':
        return 'Convirtiendo...';
      case 'tr':
        return 'Çevriliyor...';
      case 'hi':
        return 'बदला जा रहा है...';
      case 'en':
      default:
        return 'Converting...';
    }
  }

  String get result {
    switch (code) {
      case 'ur':
        return 'نتیجہ';
      case 'ar':
        return 'النتيجة';
      case 'fa':
        return 'نتیجه';
      case 'de':
        return 'Ergebnis';
      case 'zh':
        return '结果';
      case 'fr':
        return 'Résultat';
      case 'es':
        return 'Resultado';
      case 'tr':
        return 'Sonuç';
      case 'hi':
        return 'परिणाम';
      case 'en':
      default:
        return 'Result';
    }
  }

  String get equals {
    switch (code) {
      case 'ur':
        return 'برابر ہے';
      case 'ar':
        return 'يساوي';
      case 'fa':
        return 'برابر است با';
      case 'de':
        return 'entspricht';
      case 'zh':
        return '等于';
      case 'fr':
        return 'équivaut à';
      case 'es':
        return 'equivale a';
      case 'tr':
        return 'eşittir';
      case 'hi':
        return 'के बराबर है';
      case 'en':
      default:
        return 'equals';
    }
  }

  String get fetchedAt {
    switch (code) {
      case 'ur':
        return 'حاصل کیا گیا';
      case 'ar':
        return 'تم الجلب في';
      case 'fa':
        return 'دریافت شده در';
      case 'de':
        return 'Abgerufen um';
      case 'zh':
        return '获取时间';
      case 'fr':
        return 'Récupéré à';
      case 'es':
        return 'Obtenido a las';
      case 'tr':
        return 'Alınma zamanı';
      case 'hi':
        return 'प्राप्त समय';
      case 'en':
      default:
        return 'Fetched at';
    }
  }

  String get fetchingLatestRate {
    switch (code) {
      case 'ur':
        return 'تازہ ترین ریٹ حاصل کیا جا رہا ہے...';
      case 'ar':
        return 'جارٍ جلب أحدث سعر...';
      case 'fa':
        return 'در حال دریافت آخرین نرخ...';
      case 'de':
        return 'Aktueller Kurs wird abgerufen...';
      case 'zh':
        return '正在获取最新汇率...';
      case 'fr':
        return 'Récupération du dernier taux...';
      case 'es':
        return 'Obteniendo el último tipo...';
      case 'tr':
        return 'En son kur alınıyor...';
      case 'hi':
        return 'नवीनतम दर प्राप्त की जा रही है...';
      case 'en':
      default:
        return 'Fetching latest rate...';
    }
  }

  String get emptyRateMessage {
    switch (code) {
      case 'ur':
        return 'رقم درج کریں اور تازہ ترین ریٹ دیکھنے کے لیے Convert دبائیں۔';
      case 'ar':
        return 'أدخل مبلغاً واضغط تحويل لرؤية أحدث سعر.';
      case 'fa':
        return 'مبلغی وارد کنید و برای دیدن آخرین نرخ روی تبدیل بزنید.';
      case 'de':
        return 'Geben Sie einen Betrag ein und tippen Sie auf Umrechnen.';
      case 'zh':
        return '输入金额并点击转换以查看最新汇率。';
      case 'fr':
        return 'Entrez un montant et appuyez sur Convertir.';
      case 'es':
        return 'Introduce un importe y toca Convertir.';
      case 'tr':
        return 'Bir tutar girin ve en son kuru görmek için Çevir’e dokunun.';
      case 'hi':
        return 'राशि दर्ज करें और नवीनतम दर देखने के लिए बदलें दबाएं।';
      case 'en':
      default:
        return 'Enter an amount and tap Convert to see the latest rate.';
    }
  }

  String get quickPairs {
    switch (code) {
      case 'ur':
        return 'فوری جوڑے';
      case 'ar':
        return 'أزواج سريعة';
      case 'fa':
        return 'جفت‌های سریع';
      case 'de':
        return 'Schnellpaare';
      case 'zh':
        return '快捷货币对';
      case 'fr':
        return 'Paires rapides';
      case 'es':
        return 'Pares rápidos';
      case 'tr':
        return 'Hızlı Pariteler';
      case 'hi':
        return 'त्वरित जोड़े';
      case 'en':
      default:
        return 'Quick Pairs';
    }
  }

  String get noCurrenciesAvailable {
    switch (code) {
      case 'ur':
        return 'کوئی کرنسی دستیاب نہیں۔';
      case 'ar':
        return 'لا توجد عملات متاحة.';
      case 'fa':
        return 'هیچ ارزی در دسترس نیست.';
      case 'de':
        return 'Keine Währungen verfügbar.';
      case 'zh':
        return '没有可用货币。';
      case 'fr':
        return 'Aucune devise disponible.';
      case 'es':
        return 'No hay monedas disponibles.';
      case 'tr':
        return 'Kullanılabilir para birimi yok.';
      case 'hi':
        return 'कोई मुद्रा उपलब्ध नहीं है।';
      case 'en':
      default:
        return 'No currencies available.';
    }
  }

  String get exchangeNote {
    switch (code) {
      case 'ur':
        return 'ریٹس تازہ ترین دستیاب مارکیٹ ریفرنس ریٹس ہیں۔ بینک، کارڈ، یا منی ٹرانسفر ریٹس میں فیس یا مختلف اسپریڈ شامل ہو سکتے ہیں۔';
      case 'ar':
        return 'الأسعار هي أحدث أسعار مرجعية متاحة في السوق. قد تتضمن أسعار البنوك أو البطاقات أو التحويلات رسوماً أو فروقات مختلفة.';
      case 'fa':
        return 'نرخ‌ها آخرین نرخ‌های مرجع بازار هستند. نرخ بانک، کارت یا انتقال پول ممکن است شامل کارمزد یا اختلاف قیمت باشد.';
      case 'de':
        return 'Die Kurse sind die neuesten verfügbaren Marktreferenzkurse. Bank-, Karten- oder Geldtransferkurse können Gebühren oder andere Spreads enthalten.';
      case 'zh':
        return '汇率为最新可用的市场参考汇率。银行、银行卡或转账汇率可能包含手续费或不同点差。';
      case 'fr':
        return 'Les taux sont les derniers taux de référence disponibles. Les taux bancaires, de carte ou de transfert peuvent inclure des frais ou des écarts différents.';
      case 'es':
        return 'Las tasas son las últimas referencias disponibles del mercado. Los bancos, tarjetas o transferencias pueden incluir comisiones o márgenes diferentes.';
      case 'tr':
        return 'Kurlar mevcut en güncel piyasa referans kurlarıdır. Banka, kart veya para transferi kurları ücret veya farklı makas içerebilir.';
      case 'hi':
        return 'दरें नवीनतम उपलब्ध बाज़ार संदर्भ दरें हैं। बैंक, कार्ड या मनी-ट्रांसफर दरों में शुल्क या अलग स्प्रेड हो सकते हैं।';
      case 'en':
      default:
        return 'Rates are latest available market reference rates. Actual bank, card, or money-transfer rates may include fees or different spreads.';
    }
  }
}