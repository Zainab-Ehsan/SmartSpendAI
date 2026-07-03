import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/budget_model.dart';
import '../providers/budget_providers.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen>
    with SingleTickerProviderStateMixin {
  final _budgetController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  double _alertThreshold = 0.8;
  bool _isSaving = false;
  bool _hasLoadedInitialBudget = false;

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
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _saveBudget({
    required String selectedCurrency,
    required _BudgetTexts t,
  }) async {
    final amount = double.tryParse(_budgetController.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.validMonthlyBudget),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final monthKey = BudgetModel.monthKeyFromDate(DateTime.now());

      final budget = BudgetModel(
        id: monthKey,
        monthKey: monthKey,
        monthlyLimit: amount,
        alertThreshold: _alertThreshold,
        currency: selectedCurrency,
      );

      await ref.read(budgetRepositoryProvider).saveBudget(budget);

      ref.invalidate(currentMonthBudgetProvider);
      ref.invalidate(budgetStatusProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.budgetSaved(selectedCurrency),
          ),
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
        _isSaving = false;
      });
    }
  }

  Future<void> _deleteBudget(_BudgetTexts t) async {
    final monthKey = BudgetModel.monthKeyFromDate(DateTime.now());

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFEF4444),
            size: 42,
          ),
          title: Text(t.deleteBudgetTitle),
          content: Text(
            t.deleteBudgetMessage,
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

    if (shouldDelete != true) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await ref.read(budgetRepositoryProvider).deleteBudget(monthKey);

      ref.invalidate(currentMonthBudgetProvider);
      ref.invalidate(budgetStatusProvider);

      if (!mounted) return;

      _budgetController.clear();

      setState(() {
        _alertThreshold = 0.8;
        _hasLoadedInitialBudget = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.budgetDeleted),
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
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _BudgetTexts(languageCode);

    ref.listen(currentMonthBudgetProvider, (previous, next) {
      next.whenData((budget) {
        if (_hasLoadedInitialBudget) return;

        if (budget != null && budget.currency == selectedCurrency) {
          _budgetController.text = budget.monthlyLimit.toStringAsFixed(0);
          _alertThreshold = budget.alertThreshold;
        } else {
          _budgetController.clear();
          _alertThreshold = 0.8;
        }

        _hasLoadedInitialBudget = true;
      });
    });

    final budgetAsync = ref.watch(currentMonthBudgetProvider);
    final budgetStatus = ref.watch(budgetStatusProvider);

    final existingBudget = budgetAsync.when(
      data: (budget) => budget,
      loading: () => null,
      error: (_, __) => null,
    );

    final hasDifferentCurrencyBudget =
        existingBudget != null && existingBudget.currency != selectedCurrency;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.budget),
        actions: [
          IconButton(
            tooltip: t.deleteBudget,
            onPressed: budgetStatus.hasBudget && !_isSaving
                ? () => _deleteBudget(t)
                : null,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentMonthBudgetProvider);
            ref.invalidate(budgetStatusProvider);

            setState(() {
              _hasLoadedInitialBudget = false;
            });

            await Future.delayed(
              const Duration(milliseconds: 300),
            );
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
                          if (budgetAsync.isLoading ||
                              budgetStatus.isLoading) ...[
                            const LinearProgressIndicator(minHeight: 3),
                            const SizedBox(height: 16),
                          ],

                          if (budgetStatus.hasError) ...[
                            _BudgetErrorCard(t: t),
                            const SizedBox(height: 16),
                          ],

                          if (hasDifferentCurrencyBudget) ...[
                            _CurrencyChangedNoticeCard(
                              oldCurrency: existingBudget.currency,
                              selectedCurrency: selectedCurrency,
                              t: t,
                            ),
                            const SizedBox(height: 16),
                          ],

                          _BudgetHeroCard(
                            status: budgetStatus,
                            selectedCurrency: selectedCurrency,
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _BudgetFormCard(
                            budgetController: _budgetController,
                            selectedCurrency: selectedCurrency,
                            alertThreshold: _alertThreshold,
                            isSaving: _isSaving,
                            hasBudget: budgetStatus.hasBudget,
                            onThresholdChanged: (value) {
                              setState(() {
                                _alertThreshold = value;
                              });
                            },
                            onSave: () {
                              _saveBudget(
                                selectedCurrency: selectedCurrency,
                                t: t,
                              );
                            },
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _BudgetTipsCard(
                            status: budgetStatus,
                            t: t,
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

class _BudgetHeroCard extends StatelessWidget {
  final BudgetStatus status;
  final String selectedCurrency;
  final _BudgetTexts t;

  const _BudgetHeroCard({
    required this.status,
    required this.selectedCurrency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Color statusColor = colorScheme.primary;
    IconData statusIcon = Icons.savings_rounded;
    String statusTitle = t.noBudgetSet;
    String statusMessage = t.noBudgetSetMessage(selectedCurrency);

    if (status.hasBudget) {
      if (status.isOverLimit) {
        statusColor = const Color(0xFFEF4444);
        statusIcon = Icons.warning_rounded;
        statusTitle = t.budgetExceeded;
        statusMessage = t.budgetExceededMessage;
      } else if (status.isNearLimit) {
        statusColor = const Color(0xFFF59E0B);
        statusIcon = Icons.warning_amber_rounded;
        statusTitle = t.nearBudgetLimit;
        statusMessage = t.nearBudgetLimitMessage;
      } else {
        statusColor = const Color(0xFF16A34A);
        statusIcon = Icons.check_circle_rounded;
        statusTitle = t.budgetHealthy;
        statusMessage = t.budgetHealthyMessage;
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          colors: [
            statusColor,
            const Color(0xFF0F766E),
            colorScheme.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.24),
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
                    child: Icon(
                      statusIcon,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      statusTitle,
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
                statusMessage,
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              if (status.hasBudget) ...[
                Row(
                  children: [
                    Expanded(
                      child: _BudgetHeroMiniStat(
                        label: t.spent,
                        value: CurrencyFormatter.format(
                          status.spent,
                          symbol: status.currency,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BudgetHeroMiniStat(
                        label: t.limit,
                        value: CurrencyFormatter.format(
                          status.limit,
                          symbol: status.currency,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 12,
                    color: Colors.white.withOpacity(0.25),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: status.displayRatio,
                      child: Container(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${(status.usedRatio * 100).toStringAsFixed(0)}% ${t.used} • ${CurrencyFormatter.format(status.remaining, symbol: status.currency)} ${t.remaining}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ] else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BudgetHeroChip(
                      icon: Icons.currency_exchange_rounded,
                      label: selectedCurrency,
                    ),
                    _BudgetHeroChip(
                      icon: Icons.notifications_active_outlined,
                      label: t.alertThreshold,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetHeroMiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _BudgetHeroMiniStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetHeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _BudgetHeroChip({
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

class _BudgetFormCard extends StatelessWidget {
  final TextEditingController budgetController;
  final String selectedCurrency;
  final double alertThreshold;
  final bool isSaving;
  final bool hasBudget;
  final ValueChanged<double> onThresholdChanged;
  final VoidCallback onSave;
  final _BudgetTexts t;

  const _BudgetFormCard({
    required this.budgetController,
    required this.selectedCurrency,
    required this.alertThreshold,
    required this.isSaving,
    required this.hasBudget,
    required this.onThresholdChanged,
    required this.onSave,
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
          _BudgetCardHeader(
            icon: Icons.edit_calendar_rounded,
            title: t.setMonthlyBudget,
            subtitle: t.setBudgetSubtitle(selectedCurrency),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: budgetController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: t.monthlyBudget,
              hintText: t.budgetHint,
              prefixIcon: const Icon(Icons.savings_outlined),
              prefixText: '$selectedCurrency ',
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withOpacity(0.55),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: colorScheme.outlineVariant.withOpacity(0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.alertThreshold,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(alertThreshold * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Slider(
                  value: alertThreshold,
                  min: 0.5,
                  max: 1.0,
                  divisions: 5,
                  label: '${(alertThreshold * 100).toStringAsFixed(0)}%',
                  onChanged: isSaving ? null : onThresholdChanged,
                ),
                const SizedBox(height: 4),
                Text(
                  t.thresholdExample,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          CustomButton(
            text: hasBudget ? t.updateBudget : t.saveBudget,
            isLoading: isSaving,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}

class _BudgetCardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BudgetCardHeader({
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

class _CurrencyChangedNoticeCard extends StatelessWidget {
  final String oldCurrency;
  final String selectedCurrency;
  final _BudgetTexts t;

  const _CurrencyChangedNoticeCard({
    required this.oldCurrency,
    required this.selectedCurrency,
    required this.t,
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
              t.currencyChangedNotice(
                oldCurrency: oldCurrency,
                selectedCurrency: selectedCurrency,
              ),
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

class _BudgetTipsCard extends StatelessWidget {
  final BudgetStatus status;
  final _BudgetTexts t;

  const _BudgetTipsCard({
    required this.status,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    String message = t.defaultTip;
    IconData icon = Icons.lightbulb_outline_rounded;
    Color color = Theme.of(context).colorScheme.primary;

    if (status.hasBudget && status.isOverLimit) {
      message = t.overLimitTip;
      icon = Icons.warning_rounded;
      color = const Color(0xFFEF4444);
    } else if (status.hasBudget && status.isNearLimit) {
      message = t.nearLimitTip;
      icon = Icons.warning_amber_rounded;
      color = const Color(0xFFF59E0B);
    } else if (status.hasBudget) {
      message = t.healthyTip;
      icon = Icons.check_circle_rounded;
      color = const Color(0xFF16A34A);
    }

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.12),
            child: Icon(
              icon,
              color: color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                height: 1.45,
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

class _BudgetErrorCard extends StatelessWidget {
  final _BudgetTexts t;

  const _BudgetErrorCard({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.budgetLoadError,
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

class _BudgetTexts {
  final String code;

  const _BudgetTexts(this.code);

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

  String get deleteBudget => _v(
        en: 'Delete budget',
        ur: 'بجٹ delete کریں',
        ar: 'حذف الميزانية',
        fa: 'حذف بودجه',
        de: 'Budget löschen',
        zh: '删除预算',
        fr: 'Supprimer le budget',
        es: 'Eliminar presupuesto',
        tr: 'Bütçeyi sil',
        hi: 'बजट delete करें',
      );

  String get deleteBudgetTitle => _v(
        en: 'Delete budget?',
        ur: 'بجٹ delete کریں؟',
        ar: 'حذف الميزانية؟',
        fa: 'بودجه حذف شود؟',
        de: 'Budget löschen?',
        zh: '删除预算？',
        fr: 'Supprimer le budget ?',
        es: '¿Eliminar presupuesto?',
        tr: 'Bütçe silinsin mi?',
        hi: 'बजट delete करें?',
      );

  String get deleteBudgetMessage => _v(
        en: 'This will remove your budget for the current month.',
        ur: 'یہ موجودہ ماہ کا بجٹ remove کر دے گا۔',
        ar: 'سيؤدي هذا إلى إزالة ميزانية الشهر الحالي.',
        fa: 'این بودجه ماه جاری شما را حذف می‌کند.',
        de: 'Dies entfernt Ihr Budget für den aktuellen Monat.',
        zh: '这将删除你当前月份的预算。',
        fr: 'Cela supprimera votre budget du mois en cours.',
        es: 'Esto eliminará tu presupuesto del mes actual.',
        tr: 'Bu, mevcut ay bütçenizi kaldırır.',
        hi: 'यह current month का budget remove कर देगा।',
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

  String get validMonthlyBudget => _v(
        en: 'Please enter a valid monthly budget.',
        ur: 'براہ کرم درست monthly budget درج کریں۔',
        ar: 'يرجى إدخال ميزانية شهرية صالحة.',
        fa: 'لطفاً بودجه ماهانه معتبر وارد کنید.',
        de: 'Bitte geben Sie ein gültiges Monatsbudget ein.',
        zh: '请输入有效的月度预算。',
        fr: 'Veuillez saisir un budget mensuel valide.',
        es: 'Introduce un presupuesto mensual válido.',
        tr: 'Lütfen geçerli bir aylık bütçe girin.',
        hi: 'कृपया सही monthly budget दर्ज करें।',
      );

  String budgetSaved(String currency) => _v(
        en: 'Budget saved successfully in $currency.',
        ur: 'Budget کامیابی سے $currency میں save ہو گیا۔',
        ar: 'تم حفظ الميزانية بنجاح بعملة $currency.',
        fa: 'بودجه با موفقیت با $currency ذخیره شد.',
        de: 'Budget erfolgreich in $currency gespeichert.',
        zh: '预算已成功保存为 $currency。',
        fr: 'Budget enregistré avec succès en $currency.',
        es: 'Presupuesto guardado correctamente en $currency.',
        tr: 'Bütçe $currency olarak kaydedildi.',
        hi: 'Budget सफलतापूर्वक $currency में save हो गया।',
      );

  String get budgetDeleted => _v(
        en: 'Budget deleted successfully.',
        ur: 'Budget کامیابی سے delete ہو گیا۔',
        ar: 'تم حذف الميزانية بنجاح.',
        fa: 'بودجه با موفقیت حذف شد.',
        de: 'Budget erfolgreich gelöscht.',
        zh: '预算已成功删除。',
        fr: 'Budget supprimé avec succès.',
        es: 'Presupuesto eliminado correctamente.',
        tr: 'Bütçe başarıyla silindi.',
        hi: 'Budget सफलतापूर्वक delete हो गया।',
      );

  String get setMonthlyBudget => _v(
        en: 'Set Monthly Budget',
        ur: 'ماہانہ بجٹ سیٹ کریں',
        ar: 'تعيين الميزانية الشهرية',
        fa: 'تنظیم بودجه ماهانه',
        de: 'Monatsbudget festlegen',
        zh: '设置月度预算',
        fr: 'Définir le budget mensuel',
        es: 'Establecer presupuesto mensual',
        tr: 'Aylık Bütçe Belirle',
        hi: 'मासिक बजट सेट करें',
      );

  String setBudgetSubtitle(String currency) => _v(
        en:
            'Create a spending limit for this month in $currency and get warnings when you are close to it.',
        ur:
            'اس ماہ کے لیے $currency میں spending limit بنائیں اور limit کے قریب warning حاصل کریں۔',
        ar:
            'أنشئ حد إنفاق لهذا الشهر بعملة $currency واحصل على تنبيهات عند الاقتراب منه.',
        fa:
            'برای این ماه با $currency محدودیت هزینه بسازید و هنگام نزدیک شدن هشدار بگیرید.',
        de:
            'Erstellen Sie ein Ausgabenlimit für diesen Monat in $currency und erhalten Sie Warnungen.',
        zh: '以 $currency 创建本月支出限额，并在接近限额时获得提醒。',
        fr:
            'Créez une limite de dépenses en $currency pour ce mois et recevez des alertes.',
        es:
            'Crea un límite de gasto en $currency para este mes y recibe avisos.',
        tr:
            'Bu ay için $currency cinsinden harcama limiti oluşturun ve yaklaşınca uyarı alın.',
        hi:
            'इस महीने के लिए $currency में spending limit बनाएं और limit के करीब warning पाएं।',
      );

  String get monthlyBudget => _v(
        en: 'Monthly Budget',
        ur: 'ماہانہ بجٹ',
        ar: 'الميزانية الشهرية',
        fa: 'بودجه ماهانه',
        de: 'Monatsbudget',
        zh: '月度预算',
        fr: 'Budget mensuel',
        es: 'Presupuesto mensual',
        tr: 'Aylık Bütçe',
        hi: 'मासिक बजट',
      );

  String get budgetHint => _v(
        en: 'e.g. 50000',
        ur: 'مثلاً 50000',
        ar: 'مثال: 50000',
        fa: 'مثلاً 50000',
        de: 'z. B. 50000',
        zh: '例如 50000',
        fr: 'ex. 50000',
        es: 'ej. 50000',
        tr: 'örn. 50000',
        hi: 'जैसे 50000',
      );

  String get alertThreshold => _v(
        en: 'Alert Threshold',
        ur: 'Alert Threshold',
        ar: 'حد التنبيه',
        fa: 'آستانه هشدار',
        de: 'Warnschwelle',
        zh: '提醒阈值',
        fr: 'Seuil d’alerte',
        es: 'Umbral de alerta',
        tr: 'Uyarı Eşiği',
        hi: 'Alert Threshold',
      );

  String get thresholdExample => _v(
        en:
            'Example: if threshold is 80%, SmartSpend will warn you when spending reaches 80% of your budget.',
        ur:
            'مثال: اگر threshold 80% ہے تو SmartSpend spending budget کے 80% تک پہنچنے پر warning دے گا۔',
        ar:
            'مثال: إذا كان الحد 80%، سيحذرك SmartSpend عند وصول الإنفاق إلى 80% من الميزانية.',
        fa:
            'مثال: اگر آستانه 80٪ باشد، SmartSpend هنگام رسیدن هزینه به 80٪ بودجه هشدار می‌دهد.',
        de:
            'Beispiel: Bei 80% warnt SmartSpend, wenn Ausgaben 80% Ihres Budgets erreichen.',
        zh: '示例：如果阈值为80%，当支出达到预算80%时 SmartSpend 会提醒你。',
        fr:
            'Exemple : si le seuil est 80 %, SmartSpend vous alerte lorsque les dépenses atteignent 80 %.',
        es:
            'Ejemplo: si el umbral es 80%, SmartSpend te avisará cuando el gasto llegue al 80%.',
        tr:
            'Örnek: eşik %80 ise SmartSpend harcama bütçenin %80’ine ulaşınca uyarır.',
        hi:
            'उदाहरण: threshold 80% हो तो SmartSpend budget के 80% spending पर warning देगा।',
      );

  String get updateBudget => _v(
        en: 'Update Budget',
        ur: 'بجٹ اپڈیٹ کریں',
        ar: 'تحديث الميزانية',
        fa: 'به‌روزرسانی بودجه',
        de: 'Budget aktualisieren',
        zh: '更新预算',
        fr: 'Mettre à jour le budget',
        es: 'Actualizar presupuesto',
        tr: 'Bütçeyi Güncelle',
        hi: 'बजट अपडेट करें',
      );

  String get saveBudget => _v(
        en: 'Save Budget',
        ur: 'بجٹ محفوظ کریں',
        ar: 'حفظ الميزانية',
        fa: 'ذخیره بودجه',
        de: 'Budget speichern',
        zh: '保存预算',
        fr: 'Enregistrer le budget',
        es: 'Guardar presupuesto',
        tr: 'Bütçeyi Kaydet',
        hi: 'बजट सेव करें',
      );

  String get noBudgetSet => _v(
        en: 'No budget set',
        ur: 'بجٹ سیٹ نہیں',
        ar: 'لا توجد ميزانية',
        fa: 'بودجه تنظیم نشده',
        de: 'Kein Budget festgelegt',
        zh: '未设置预算',
        fr: 'Aucun budget défini',
        es: 'Sin presupuesto',
        tr: 'Bütçe yok',
        hi: 'बजट सेट नहीं',
      );

  String noBudgetSetMessage(String currency) => _v(
        en: 'Set a monthly budget in $currency to track your spending limit.',
        ur:
            'اپنی spending limit track کرنے کے لیے $currency میں ماہانہ بجٹ سیٹ کریں۔',
        ar:
            'قم بتعيين ميزانية شهرية بعملة $currency لتتبع حد الإنفاق.',
        fa:
            'برای پیگیری محدودیت هزینه، بودجه ماهانه را با $currency تنظیم کنید.',
        de:
            'Legen Sie ein Monatsbudget in $currency fest, um Ihr Ausgabenlimit zu verfolgen.',
        zh: '以 $currency 设置月度预算以跟踪支出限额。',
        fr:
            'Définissez un budget mensuel en $currency pour suivre votre limite.',
        es:
            'Establece un presupuesto mensual en $currency para controlar tu límite.',
        tr:
            'Harcama limitinizi takip etmek için $currency cinsinden bütçe belirleyin.',
        hi:
            'अपनी spending limit track करने के लिए $currency में monthly budget set करें।',
      );

  String get budgetExceeded => _v(
        en: 'Budget exceeded',
        ur: 'بجٹ سے تجاوز',
        ar: 'تم تجاوز الميزانية',
        fa: 'بودجه رد شد',
        de: 'Budget überschritten',
        zh: '超出预算',
        fr: 'Budget dépassé',
        es: 'Presupuesto excedido',
        tr: 'Bütçe aşıldı',
        hi: 'बजट पार हो गया',
      );

  String get budgetExceededMessage => _v(
        en: 'You have spent more than your monthly budget.',
        ur: 'آپ ماہانہ بجٹ سے زیادہ خرچ کر چکے ہیں۔',
        ar: 'لقد أنفقت أكثر من ميزانيتك الشهرية.',
        fa: 'شما بیش از بودجه ماهانه خرج کرده‌اید.',
        de: 'Sie haben mehr als Ihr Monatsbudget ausgegeben.',
        zh: '你的支出已超过月度预算。',
        fr: 'Vous avez dépensé plus que votre budget mensuel.',
        es: 'Has gastado más que tu presupuesto mensual.',
        tr: 'Aylık bütçenizden fazla harcadınız.',
        hi: 'आप monthly budget से ज्यादा खर्च कर चुके हैं।',
      );

  String get nearBudgetLimit => _v(
        en: 'Near budget limit',
        ur: 'بجٹ limit کے قریب',
        ar: 'قريب من حد الميزانية',
        fa: 'نزدیک حد بودجه',
        de: 'Nahe am Budgetlimit',
        zh: '接近预算限额',
        fr: 'Proche de la limite',
        es: 'Cerca del límite',
        tr: 'Bütçe limitine yakın',
        hi: 'बजट सीमा के करीब',
      );

  String get nearBudgetLimitMessage => _v(
        en: 'You are close to your monthly budget limit.',
        ur: 'آپ ماہانہ بجٹ limit کے قریب ہیں۔',
        ar: 'أنت قريب من حد ميزانيتك الشهرية.',
        fa: 'به حد بودجه ماهانه نزدیک هستید.',
        de: 'Sie sind nahe an Ihrem Monatsbudgetlimit.',
        zh: '你接近月度预算限额。',
        fr: 'Vous êtes proche de votre limite mensuelle.',
        es: 'Estás cerca de tu límite mensual.',
        tr: 'Aylık bütçe limitinize yakınsınız.',
        hi: 'आप monthly budget limit के करीब हैं।',
      );

  String get budgetHealthy => _v(
        en: 'Budget is healthy',
        ur: 'بجٹ بہتر ہے',
        ar: 'الميزانية جيدة',
        fa: 'بودجه سالم است',
        de: 'Budget ist gesund',
        zh: '预算健康',
        fr: 'Budget sain',
        es: 'Presupuesto saludable',
        tr: 'Bütçe sağlıklı',
        hi: 'बजट अच्छा है',
      );

  String get budgetHealthyMessage => _v(
        en: 'Your spending is currently within budget.',
        ur: 'آپ کی spending ابھی budget کے اندر ہے۔',
        ar: 'إنفاقك حالياً ضمن الميزانية.',
        fa: 'هزینه شما در حال حاضر در محدوده بودجه است.',
        de: 'Ihre Ausgaben liegen derzeit im Budget.',
        zh: '你当前的支出在预算内。',
        fr: 'Vos dépenses sont actuellement dans le budget.',
        es: 'Tu gasto está actualmente dentro del presupuesto.',
        tr: 'Harcamanız şu anda bütçe içinde.',
        hi: 'आपकी spending अभी budget के अंदर है।',
      );

  String get spent => _v(
        en: 'Spent',
        ur: 'خرچ',
        ar: 'تم إنفاقه',
        fa: 'خرج شده',
        de: 'Ausgegeben',
        zh: '已花费',
        fr: 'Dépensé',
        es: 'Gastado',
        tr: 'Harcanan',
        hi: 'खर्च',
      );

  String get limit => _v(
        en: 'Limit',
        ur: 'Limit',
        ar: 'الحد',
        fa: 'حد',
        de: 'Limit',
        zh: '限额',
        fr: 'Limite',
        es: 'Límite',
        tr: 'Limit',
        hi: 'Limit',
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

  String get remaining => _v(
        en: 'remaining',
        ur: 'باقی',
        ar: 'متبقي',
        fa: 'باقی',
        de: 'übrig',
        zh: '剩余',
        fr: 'restant',
        es: 'restante',
        tr: 'kalan',
        hi: 'बाकी',
      );

  String currencyChangedNotice({
    required String oldCurrency,
    required String selectedCurrency,
  }) {
    return _v(
      en:
          'You previously saved this month budget in $oldCurrency. Your selected base currency is now $selectedCurrency. Save a new budget amount in $selectedCurrency to continue tracking accurately.',
      ur:
          'آپ نے اس ماہ کا بجٹ پہلے $oldCurrency میں save کیا تھا۔ اب selected base currency $selectedCurrency ہے۔ Accurate tracking کے لیے $selectedCurrency میں نیا budget save کریں۔',
      ar:
          'لقد حفظت ميزانية هذا الشهر سابقاً بعملة $oldCurrency. عملتك الأساسية الآن $selectedCurrency. احفظ ميزانية جديدة بعملة $selectedCurrency للمتابعة بدقة.',
      fa:
          'بودجه این ماه قبلاً با $oldCurrency ذخیره شده بود. ارز پایه فعلی $selectedCurrency است. برای پیگیری دقیق، بودجه جدید با $selectedCurrency ذخیره کنید.',
      de:
          'Sie haben dieses Monatsbudget zuvor in $oldCurrency gespeichert. Ihre Basiswährung ist jetzt $selectedCurrency. Speichern Sie ein neues Budget in $selectedCurrency.',
      zh:
          '你之前以 $oldCurrency 保存了本月预算。当前基础货币为 $selectedCurrency。请以 $selectedCurrency 保存新预算以准确跟踪。',
      fr:
          'Vous avez enregistré ce budget en $oldCurrency. Votre devise de base est maintenant $selectedCurrency. Enregistrez un nouveau budget en $selectedCurrency.',
      es:
          'Guardaste este presupuesto en $oldCurrency. Tu moneda base ahora es $selectedCurrency. Guarda un nuevo presupuesto en $selectedCurrency.',
      tr:
          'Bu ay bütçesini daha önce $oldCurrency olarak kaydettiniz. Temel para birimi artık $selectedCurrency. Doğru takip için $selectedCurrency olarak yeni bütçe kaydedin.',
      hi:
          'आपने इस महीने का budget पहले $oldCurrency में save किया था। अब selected base currency $selectedCurrency है। Accurate tracking के लिए $selectedCurrency में नया budget save करें।',
    );
  }

  String get defaultTip => _v(
        en:
            'Set a realistic monthly budget based on your income and regular expenses.',
        ur:
            'اپنی income اور regular expenses کے مطابق realistic monthly budget set کریں۔',
        ar:
            'حدد ميزانية شهرية واقعية بناءً على دخلك ومصروفاتك المنتظمة.',
        fa:
            'بودجه ماهانه واقع‌بینانه بر اساس درآمد و هزینه‌های ثابت تنظیم کنید.',
        de:
            'Setzen Sie ein realistisches Monatsbudget basierend auf Einkommen und regelmäßigen Ausgaben.',
        zh: '根据收入和固定支出设置现实的月度预算。',
        fr:
            'Définissez un budget mensuel réaliste selon vos revenus et dépenses régulières.',
        es:
            'Establece un presupuesto mensual realista según ingresos y gastos regulares.',
        tr:
            'Gelirinize ve düzenli giderlerinize göre gerçekçi bir aylık bütçe belirleyin.',
        hi:
            'अपनी income और regular expenses के हिसाब से realistic monthly budget set करें।',
      );

  String get overLimitTip => _v(
        en:
            'Pause non-essential spending and review your biggest categories in Analytics.',
        ur:
            'Non-essential spending روکیں اور Analytics میں biggest categories review کریں۔',
        ar:
            'أوقف الإنفاق غير الضروري وراجع أكبر الفئات في التحليلات.',
        fa:
            'هزینه‌های غیرضروری را متوقف کنید و دسته‌های بزرگ را در تحلیل‌ها بررسی کنید.',
        de:
            'Stoppen Sie nicht notwendige Ausgaben und prüfen Sie die größten Kategorien in den Analysen.',
        zh: '暂停非必要支出，并在分析中查看最大支出类别。',
        fr:
            'Mettez en pause les dépenses non essentielles et vérifiez vos principales catégories.',
        es:
            'Pausa gastos no esenciales y revisa tus mayores categorías en Analíticas.',
        tr:
            'Gereksiz harcamaları durdurun ve Analizler’de en büyük kategorileri inceleyin.',
        hi:
            'Non-essential spending रोकें और Analytics में biggest categories review करें।',
      );

  String get nearLimitTip => _v(
        en:
            'You are close to the limit. Try reducing flexible expenses for the rest of the month.',
        ur:
            'آپ limit کے قریب ہیں۔ باقی ماہ flexible expenses کم کرنے کی کوشش کریں۔',
        ar:
            'أنت قريب من الحد. حاول تقليل المصروفات المرنة لبقية الشهر.',
        fa:
            'به حد نزدیک هستید. هزینه‌های انعطاف‌پذیر را برای باقی ماه کاهش دهید.',
        de:
            'Sie sind nahe am Limit. Reduzieren Sie flexible Ausgaben für den Rest des Monats.',
        zh: '你接近限额。尝试减少本月剩余时间的灵活支出。',
        fr:
            'Vous êtes proche de la limite. Réduisez les dépenses flexibles.',
        es:
            'Estás cerca del límite. Reduce gastos flexibles el resto del mes.',
        tr:
            'Limite yaklaştınız. Ayın kalanı için esnek giderleri azaltın.',
        hi:
            'आप limit के करीब हैं। बाकी महीने flexible expenses कम करें।',
      );

  String get healthyTip => _v(
        en:
            'Nice work. Keep tracking expenses regularly to stay within budget.',
        ur:
            'Nice work۔ Budget میں رہنے کے لیے expenses regularly track کرتے رہیں۔',
        ar:
            'عمل جيد. استمر في تتبع المصروفات بانتظام للبقاء ضمن الميزانية.',
        fa:
            'عالی است. برای ماندن در بودجه، هزینه‌ها را منظم ثبت کنید.',
        de:
            'Gute Arbeit. Erfassen Sie Ausgaben regelmäßig, um im Budget zu bleiben.',
        zh: '做得好。继续定期记录支出以保持在预算内。',
        fr:
            'Bien joué. Continuez à suivre les dépenses pour rester dans le budget.',
        es:
            'Buen trabajo. Sigue registrando gastos para mantenerte dentro del presupuesto.',
        tr:
            'İyi iş. Bütçe içinde kalmak için giderleri düzenli takip edin.',
        hi:
            'Nice work। Budget में रहने के लिए expenses regularly track करें।',
      );

  String get budgetLoadError => _v(
        en: 'Could not load budget information. Pull down to refresh.',
        ur: 'Budget information load نہیں ہو سکی۔ Refresh کے لیے pull down کریں۔',
        ar: 'تعذر تحميل معلومات الميزانية. اسحب للأسفل للتحديث.',
        fa: 'اطلاعات بودجه بارگذاری نشد. برای تازه‌سازی پایین بکشید.',
        de:
            'Budgetinformationen konnten nicht geladen werden. Zum Aktualisieren nach unten ziehen.',
        zh: '无法加载预算信息。下拉刷新。',
        fr:
            'Impossible de charger les informations du budget. Tirez pour actualiser.',
        es:
            'No se pudo cargar la información del presupuesto. Desliza para actualizar.',
        tr: 'Bütçe bilgileri yüklenemedi. Yenilemek için aşağı çekin.',
        hi: 'Budget information load नहीं हुई। Refresh के लिए pull down करें।',
      );
}