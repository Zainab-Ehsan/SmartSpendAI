import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../profile/data/user_settings_model.dart';
import '../../profile/providers/user_settings_providers.dart';
import '../data/savings_goal_model.dart';
import '../providers/savings_goal_providers.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final summary = ref.watch(savingsGoalsSummaryProvider);
    final selectedCurrency = ref.watch(selectedBaseCurrencyProvider);
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _SavingsTexts(languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.savingsGoals),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showGoalForm(
            context: context,
            ref: ref,
            selectedCurrency: selectedCurrency,
            t: t,
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(t.newGoal),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(savingsGoalsProvider);
            ref.invalidate(savingsGoalsSummaryProvider);

            await Future.delayed(const Duration(milliseconds: 300));
          },
          child: goalsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, _) {
              return _SavingsGoalsErrorState(
                message: error.toString(),
                t: t,
              );
            },
            data: (goals) {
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
                          _SavingsGoalsHeaderCard(
                            summary: summary,
                            t: t,
                          ),
                          const SizedBox(height: 16),
                          if (goals.isEmpty)
                            _EmptySavingsGoalsCard(
                              t: t,
                              onCreateGoal: () {
                                _showGoalForm(
                                  context: context,
                                  ref: ref,
                                  selectedCurrency: selectedCurrency,
                                  t: t,
                                );
                              },
                            )
                          else
                            ...List.generate(goals.length, (index) {
                              final goal = goals[index];

                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: index == goals.length - 1 ? 96 : 12,
                                ),
                                child: _SavingsGoalCard(
                                  goal: goal,
                                  t: t,
                                  onAddMoney: () {
                                    _showContributionDialog(
                                      context: context,
                                      ref: ref,
                                      goal: goal,
                                      t: t,
                                    );
                                  },
                                  onEdit: () {
                                    _showGoalForm(
                                      context: context,
                                      ref: ref,
                                      selectedCurrency: selectedCurrency,
                                      existingGoal: goal,
                                      t: t,
                                    );
                                  },
                                  onDelete: () {
                                    _deleteGoal(
                                      context: context,
                                      ref: ref,
                                      goal: goal,
                                      t: t,
                                    );
                                  },
                                ),
                              );
                            }),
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

  Future<void> _showGoalForm({
    required BuildContext context,
    required WidgetRef ref,
    required String selectedCurrency,
    required _SavingsTexts t,
    SavingsGoalModel? existingGoal,
  }) async {
    final result = await showDialog<_SavingsGoalFormData>(
      context: context,
      builder: (context) {
        return _SavingsGoalFormDialog(
          selectedCurrency: selectedCurrency,
          existingGoal: existingGoal,
          t: t,
        );
      },
    );

    if (result == null) return;

    try {
      final repository = ref.read(savingsGoalRepositoryProvider);

      if (existingGoal == null) {
        await repository.addGoal(
          SavingsGoalModel(
            id: '',
            title: result.title,
            targetAmount: result.targetAmount,
            savedAmount: result.savedAmount,
            currency: result.currency,
            note: result.note,
            targetDate: null,
            createdAt: null,
            updatedAt: null,
          ),
        );
      } else {
        await repository.updateGoal(
          existingGoal.copyWith(
            title: result.title,
            targetAmount: result.targetAmount,
            savedAmount: result.savedAmount,
            currency: result.currency,
            note: result.note,
          ),
        );
      }

      ref.invalidate(savingsGoalsProvider);
      ref.invalidate(savingsGoalsSummaryProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingGoal == null ? t.goalCreated : t.goalUpdated,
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

  Future<void> _showContributionDialog({
    required BuildContext context,
    required WidgetRef ref,
    required SavingsGoalModel goal,
    required _SavingsTexts t,
  }) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (context) {
        return _ContributionDialog(
          goal: goal,
          t: t,
        );
      },
    );

    if (amount == null) return;

    try {
      await ref.read(savingsGoalRepositoryProvider).addContribution(
            goalId: goal.id,
            amount: amount,
          );

      ref.invalidate(savingsGoalsProvider);
      ref.invalidate(savingsGoalsSummaryProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.contributionAdded),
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

  Future<void> _deleteGoal({
    required BuildContext context,
    required WidgetRef ref,
    required SavingsGoalModel goal,
    required _SavingsTexts t,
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
          title: Text(t.deleteGoalQuestion),
          content: Text(
            t.deleteGoalMessage(goal.title),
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
      await ref.read(savingsGoalRepositoryProvider).deleteGoal(goal.id);

      ref.invalidate(savingsGoalsProvider);
      ref.invalidate(savingsGoalsSummaryProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.goalDeleted),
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
}

class _SavingsGoalsHeaderCard extends StatelessWidget {
  final SavingsGoalsSummary summary;
  final _SavingsTexts t;

  const _SavingsGoalsHeaderCard({
    required this.summary,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final progressPercent = (summary.averageProgress * 100).toStringAsFixed(0);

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
                      Icons.savings_rounded,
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
                          t.savingsGoals,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            t.goalsCount(summary.totalGoals),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 12,
                  color: Colors.white.withOpacity(0.20),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: summary.averageProgress.clamp(0.0, 1.0),
                    child: Container(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderChip(
                    text: t.avgProgress(progressPercent),
                    icon: Icons.trending_up_rounded,
                  ),
                  _HeaderChip(
                    text: t.activeGoals(summary.activeGoals),
                    icon: Icons.flag_outlined,
                  ),
                  _HeaderChip(
                    text: t.completedGoals(summary.completedGoals),
                    icon: Icons.check_circle_outline_rounded,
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

class _SavingsGoalCard extends StatelessWidget {
  final SavingsGoalModel goal;
  final VoidCallback onAddMoney;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final _SavingsTexts t;

  const _SavingsGoalCard({
    required this.goal,
    required this.onAddMoney,
    required this.onEdit,
    required this.onDelete,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final progressPercent = (goal.progressRatio * 100).toStringAsFixed(0);
    final color = goal.isCompleted
        ? const Color(0xFF16A34A)
        : Theme.of(context).colorScheme.primary;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.12),
                child: Icon(
                  goal.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.savings_rounded,
                  color: color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goal.isCompleted
                          ? t.goalCompleted
                          : t.remainingAmount(
                              CurrencyFormatter.format(
                                goal.remainingAmount,
                                symbol: goal.currency,
                              ),
                            ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) {
                  return [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined),
                          const SizedBox(width: 10),
                          Text(t.edit),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 10),
                          Text(t.delete),
                        ],
                      ),
                    ),
                  ];
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _GoalAmountBox(
                  title: t.saved,
                  value: CurrencyFormatter.format(
                    goal.savedAmount,
                    symbol: goal.currency,
                  ),
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GoalAmountBox(
                  title: t.target,
                  value: CurrencyFormatter.format(
                    goal.targetAmount,
                    symbol: goal.currency,
                  ),
                  color: const Color(0xFF2563EB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.progress,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '$progressPercent%',
                style: TextStyle(
                  color: color,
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
              color: color.withOpacity(0.12),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: goal.progressRatio.clamp(0.0, 1.0),
                child: Container(
                  color: color,
                ),
              ),
            ),
          ),
          if (goal.note.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              goal.note,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: goal.isCompleted ? null : onAddMoney,
              icon: const Icon(Icons.add_rounded),
              label: Text(goal.isCompleted ? t.completed : t.addMoney),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalAmountBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _GoalAmountBox({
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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

class _SavingsGoalFormDialog extends StatefulWidget {
  final String selectedCurrency;
  final SavingsGoalModel? existingGoal;
  final _SavingsTexts t;

  const _SavingsGoalFormDialog({
    required this.selectedCurrency,
    required this.existingGoal,
    required this.t,
  });

  @override
  State<_SavingsGoalFormDialog> createState() => _SavingsGoalFormDialogState();
}

class _SavingsGoalFormDialogState extends State<_SavingsGoalFormDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _targetAmountController;
  late final TextEditingController _savedAmountController;
  late final TextEditingController _noteController;

  late String _currency;

  @override
  void initState() {
    super.initState();

    final existingGoal = widget.existingGoal;

    _titleController = TextEditingController(
      text: existingGoal?.title ?? '',
    );

    _targetAmountController = TextEditingController(
      text: existingGoal == null
          ? ''
          : existingGoal.targetAmount.toStringAsFixed(0),
    );

    _savedAmountController = TextEditingController(
      text: existingGoal == null
          ? '0'
          : existingGoal.savedAmount.toStringAsFixed(0),
    );

    _noteController = TextEditingController(
      text: existingGoal?.note ?? '',
    );

    _currency = existingGoal?.currency ?? widget.selectedCurrency;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetAmountController.dispose();
    _savedAmountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    final targetAmount = double.tryParse(
          _targetAmountController.text.trim(),
        ) ??
        0;
    final savedAmount = double.tryParse(
          _savedAmountController.text.trim(),
        ) ??
        0;
    final note = _noteController.text.trim();

    if (title.isEmpty) {
      _showMessage(widget.t.enterGoalTitle);
      return;
    }

    if (targetAmount <= 0) {
      _showMessage(widget.t.targetGreaterThanZero);
      return;
    }

    if (savedAmount < 0) {
      _showMessage(widget.t.savedCannotBeNegative);
      return;
    }

    if (savedAmount > targetAmount) {
      _showMessage(widget.t.savedCannotExceedTarget);
      return;
    }

    Navigator.pop(
      context,
      _SavingsGoalFormData(
        title: title,
        targetAmount: targetAmount,
        savedAmount: savedAmount,
        currency: _currency,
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
    final isEditing = widget.existingGoal != null;

    return AlertDialog(
      title: Text(isEditing ? widget.t.editSavingsGoal : widget.t.newSavingsGoal),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: widget.t.goalTitle,
                hintText: widget.t.goalTitleHint,
                prefixIcon: const Icon(Icons.flag_outlined),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _currency,
              decoration: InputDecoration(
                labelText: widget.t.currency,
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
              items: UserSettingsModel.supportedBaseCurrencies.map((currency) {
                return DropdownMenuItem(
                  value: currency,
                  child: Text(currency),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _currency = value;
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _targetAmountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[0-9.]'),
                ),
              ],
              decoration: InputDecoration(
                labelText: widget.t.targetAmount,
                prefixIcon: const Icon(Icons.track_changes_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _savedAmountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[0-9.]'),
                ),
              ],
              decoration: InputDecoration(
                labelText: widget.t.alreadySaved,
                prefixIcon: const Icon(Icons.savings_outlined),
              ),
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

class _ContributionDialog extends StatefulWidget {
  final SavingsGoalModel goal;
  final _SavingsTexts t;

  const _ContributionDialog({
    required this.goal,
    required this.t,
  });

  @override
  State<_ContributionDialog> createState() => _ContributionDialogState();
}

class _ContributionDialogState extends State<_ContributionDialog> {
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.t.contributionGreaterThanZero),
        ),
      );
      return;
    }

    if (amount > widget.goal.remainingAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.t.maximumAllowed(
              CurrencyFormatter.format(
                widget.goal.remainingAmount,
                symbol: widget.goal.currency,
              ),
            ),
          ),
        ),
      );
      return;
    }

    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.t.addMoney),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.goal.title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.t.remainingLabel(
              CurrencyFormatter.format(
                widget.goal.remainingAmount,
                symbol: widget.goal.currency,
              ),
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            autofocus: true,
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
              prefixIcon: const Icon(Icons.add_card_rounded),
              suffixText: widget.goal.currency,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.t.cancel),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.add_rounded),
          label: Text(widget.t.add),
        ),
      ],
    );
  }
}

class _SavingsGoalFormData {
  final String title;
  final double targetAmount;
  final double savedAmount;
  final String currency;
  final String note;

  const _SavingsGoalFormData({
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.currency,
    required this.note,
  });
}

class _EmptySavingsGoalsCard extends StatelessWidget {
  final VoidCallback onCreateGoal;
  final _SavingsTexts t;

  const _EmptySavingsGoalsCard({
    required this.onCreateGoal,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(
            Icons.savings_outlined,
            size: 56,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            t.noSavingsGoalsYet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.emptyGoalsMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreateGoal,
            icon: const Icon(Icons.add_rounded),
            label: Text(t.createGoal),
          ),
        ],
      ),
    );
  }
}

class _SavingsGoalsErrorState extends StatelessWidget {
  final String message;
  final _SavingsTexts t;

  const _SavingsGoalsErrorState({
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
                t.savingsGoalsFailed,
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
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsTexts {
  final String code;

  const _SavingsTexts(this.code);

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

  String get savingsGoals => _v(
        en: 'Savings Goals',
        ur: 'سیونگ گولز',
        ar: 'أهداف الادخار',
        fa: 'اهداف پس‌انداز',
        de: 'Sparziele',
        zh: '储蓄目标',
        fr: 'Objectifs d’épargne',
        es: 'Metas de ahorro',
        tr: 'Tasarruf Hedefleri',
        hi: 'बचत लक्ष्य',
      );

  String get newGoal => _v(
        en: 'New Goal',
        ur: 'نیا گول',
        ar: 'هدف جديد',
        fa: 'هدف جدید',
        de: 'Neues Ziel',
        zh: '新目标',
        fr: 'Nouvel objectif',
        es: 'Nueva meta',
        tr: 'Yeni Hedef',
        hi: 'नया लक्ष्य',
      );

  String goalsCount(int count) => _v(
        en: '$count Goals',
        ur: '$count گولز',
        ar: '$count أهداف',
        fa: '$count هدف',
        de: '$count Ziele',
        zh: '$count 个目标',
        fr: '$count objectifs',
        es: '$count metas',
        tr: '$count hedef',
        hi: '$count लक्ष्य',
      );

  String avgProgress(String percent) => _v(
        en: '$percent% Avg Progress',
        ur: '$percent% اوسط progress',
        ar: '$percent% متوسط التقدم',
        fa: '$percent% میانگین پیشرفت',
        de: '$percent% Ø Fortschritt',
        zh: '$percent% 平均进度',
        fr: '$percent% progression moyenne',
        es: '$percent% progreso promedio',
        tr: '$percent% ortalama ilerleme',
        hi: '$percent% औसत प्रगति',
      );

  String activeGoals(int count) => _v(
        en: '$count Active',
        ur: '$count active',
        ar: '$count نشط',
        fa: '$count فعال',
        de: '$count aktiv',
        zh: '$count 个活跃',
        fr: '$count actifs',
        es: '$count activas',
        tr: '$count aktif',
        hi: '$count सक्रिय',
      );

  String completedGoals(int count) => _v(
        en: '$count Completed',
        ur: '$count completed',
        ar: '$count مكتمل',
        fa: '$count تکمیل‌شده',
        de: '$count abgeschlossen',
        zh: '$count 个已完成',
        fr: '$count terminés',
        es: '$count completadas',
        tr: '$count tamamlandı',
        hi: '$count पूर्ण',
      );

  String get goalCompleted => _v(
        en: 'Goal completed',
        ur: 'Goal مکمل ہو گیا',
        ar: 'تم إكمال الهدف',
        fa: 'هدف تکمیل شد',
        de: 'Ziel erreicht',
        zh: '目标已完成',
        fr: 'Objectif terminé',
        es: 'Meta completada',
        tr: 'Hedef tamamlandı',
        hi: 'लक्ष्य पूरा हो गया',
      );

  String remainingAmount(String amount) => _v(
        en: '$amount remaining',
        ur: '$amount باقی',
        ar: '$amount متبقي',
        fa: '$amount باقی مانده',
        de: '$amount übrig',
        zh: '剩余 $amount',
        fr: '$amount restant',
        es: '$amount restante',
        tr: '$amount kaldı',
        hi: '$amount बाकी',
      );

  String get edit => _v(en: 'Edit', ur: 'Edit', ar: 'تعديل', fa: 'ویرایش', de: 'Bearbeiten', zh: '编辑', fr: 'Modifier', es: 'Editar', tr: 'Düzenle', hi: 'Edit');
  String get delete => _v(en: 'Delete', ur: 'Delete', ar: 'حذف', fa: 'حذف', de: 'Löschen', zh: '删除', fr: 'Supprimer', es: 'Eliminar', tr: 'Sil', hi: 'Delete');
  String get saved => _v(en: 'Saved', ur: 'Saved', ar: 'المحفوظ', fa: 'ذخیره‌شده', de: 'Gespart', zh: '已储蓄', fr: 'Épargné', es: 'Ahorrado', tr: 'Birikmiş', hi: 'Saved');
  String get target => _v(en: 'Target', ur: 'Target', ar: 'الهدف', fa: 'هدف', de: 'Ziel', zh: '目标', fr: 'Objectif', es: 'Objetivo', tr: 'Hedef', hi: 'Target');
  String get progress => _v(en: 'Progress', ur: 'Progress', ar: 'التقدم', fa: 'پیشرفت', de: 'Fortschritt', zh: '进度', fr: 'Progression', es: 'Progreso', tr: 'İlerleme', hi: 'Progress');
  String get completed => _v(en: 'Completed', ur: 'Completed', ar: 'مكتمل', fa: 'تکمیل‌شده', de: 'Abgeschlossen', zh: '已完成', fr: 'Terminé', es: 'Completado', tr: 'Tamamlandı', hi: 'Completed');

  String get addMoney => _v(
        en: 'Add Money',
        ur: 'Money Add کریں',
        ar: 'إضافة مال',
        fa: 'افزودن پول',
        de: 'Geld hinzufügen',
        zh: '添加金额',
        fr: 'Ajouter de l’argent',
        es: 'Añadir dinero',
        tr: 'Para Ekle',
        hi: 'Money Add करें',
      );

  String get editSavingsGoal => _v(en: 'Edit Savings Goal', ur: 'Savings Goal Edit کریں', ar: 'تعديل هدف الادخار', fa: 'ویرایش هدف پس‌انداز', de: 'Sparziel bearbeiten', zh: '编辑储蓄目标', fr: 'Modifier l’objectif', es: 'Editar meta', tr: 'Tasarruf Hedefini Düzenle', hi: 'Savings Goal Edit करें');
  String get newSavingsGoal => _v(en: 'New Savings Goal', ur: 'نیا Savings Goal', ar: 'هدف ادخار جديد', fa: 'هدف پس‌انداز جدید', de: 'Neues Sparziel', zh: '新储蓄目标', fr: 'Nouvel objectif', es: 'Nueva meta de ahorro', tr: 'Yeni Tasarruf Hedefi', hi: 'नया Savings Goal');
  String get goalTitle => _v(en: 'Goal Title', ur: 'Goal Title', ar: 'عنوان الهدف', fa: 'عنوان هدف', de: 'Zieltitel', zh: '目标标题', fr: 'Titre de l’objectif', es: 'Título de la meta', tr: 'Hedef Başlığı', hi: 'Goal Title');
  String get goalTitleHint => _v(en: 'Example: New Laptop', ur: 'مثلاً New Laptop', ar: 'مثال: حاسوب جديد', fa: 'مثلاً لپ‌تاپ جدید', de: 'Beispiel: Neuer Laptop', zh: '例如：新笔记本电脑', fr: 'Exemple : nouvel ordinateur', es: 'Ejemplo: laptop nueva', tr: 'Örnek: Yeni Laptop', hi: 'Example: New Laptop');
  String get currency => _v(en: 'Currency', ur: 'کرنسی', ar: 'العملة', fa: 'ارز', de: 'Währung', zh: '货币', fr: 'Devise', es: 'Moneda', tr: 'Para Birimi', hi: 'Currency');
  String get targetAmount => _v(en: 'Target Amount', ur: 'Target Amount', ar: 'المبلغ المستهدف', fa: 'مبلغ هدف', de: 'Zielbetrag', zh: '目标金额', fr: 'Montant cible', es: 'Monto objetivo', tr: 'Hedef Tutar', hi: 'Target Amount');
  String get alreadySaved => _v(en: 'Already Saved', ur: 'Already Saved', ar: 'تم ادخاره بالفعل', fa: 'قبلاً ذخیره شده', de: 'Bereits gespart', zh: '已储蓄', fr: 'Déjà épargné', es: 'Ya ahorrado', tr: 'Zaten Birikmiş', hi: 'Already Saved');
  String get noteOptional => _v(en: 'Note Optional', ur: 'Note Optional', ar: 'ملاحظة اختيارية', fa: 'یادداشت اختیاری', de: 'Notiz optional', zh: '备注（可选）', fr: 'Note facultative', es: 'Nota opcional', tr: 'Not isteğe bağlı', hi: 'Note Optional');

  String get cancel => _v(en: 'Cancel', ur: 'منسوخ', ar: 'إلغاء', fa: 'لغو', de: 'Abbrechen', zh: '取消', fr: 'Annuler', es: 'Cancelar', tr: 'İptal', hi: 'रद्द करें');
  String get save => _v(en: 'Save', ur: 'Save', ar: 'حفظ', fa: 'ذخیره', de: 'Speichern', zh: '保存', fr: 'Enregistrer', es: 'Guardar', tr: 'Kaydet', hi: 'Save');
  String get create => _v(en: 'Create', ur: 'Create', ar: 'إنشاء', fa: 'ایجاد', de: 'Erstellen', zh: '创建', fr: 'Créer', es: 'Crear', tr: 'Oluştur', hi: 'Create');
  String get add => _v(en: 'Add', ur: 'Add', ar: 'إضافة', fa: 'افزودن', de: 'Hinzufügen', zh: '添加', fr: 'Ajouter', es: 'Añadir', tr: 'Ekle', hi: 'Add');
  String get amount => _v(en: 'Amount', ur: 'Amount', ar: 'المبلغ', fa: 'مبلغ', de: 'Betrag', zh: '金额', fr: 'Montant', es: 'Importe', tr: 'Tutar', hi: 'Amount');

  String get enterGoalTitle => _v(en: 'Please enter a goal title.', ur: 'براہ کرم goal title درج کریں۔', ar: 'يرجى إدخال عنوان الهدف.', fa: 'لطفاً عنوان هدف را وارد کنید.', de: 'Bitte geben Sie einen Zieltitel ein.', zh: '请输入目标标题。', fr: 'Veuillez saisir un titre.', es: 'Introduce un título.', tr: 'Lütfen hedef başlığı girin.', hi: 'कृपया goal title दर्ज करें।');
  String get targetGreaterThanZero => _v(en: 'Target amount must be greater than zero.', ur: 'Target amount zero سے زیادہ ہونا چاہیے۔', ar: 'يجب أن يكون المبلغ المستهدف أكبر من صفر.', fa: 'مبلغ هدف باید بیشتر از صفر باشد.', de: 'Zielbetrag muss größer als null sein.', zh: '目标金额必须大于零。', fr: 'Le montant cible doit être supérieur à zéro.', es: 'El monto objetivo debe ser mayor que cero.', tr: 'Hedef tutar sıfırdan büyük olmalı.', hi: 'Target amount zero से ज्यादा होना चाहिए।');
  String get savedCannotBeNegative => _v(en: 'Saved amount cannot be negative.', ur: 'Saved amount negative نہیں ہو سکتا۔', ar: 'لا يمكن أن يكون المبلغ المدخر سالباً.', fa: 'مبلغ ذخیره‌شده نمی‌تواند منفی باشد.', de: 'Gesparter Betrag darf nicht negativ sein.', zh: '已储蓄金额不能为负。', fr: 'Le montant épargné ne peut pas être négatif.', es: 'El monto ahorrado no puede ser negativo.', tr: 'Birikmiş tutar negatif olamaz.', hi: 'Saved amount negative नहीं हो सकता।');
  String get savedCannotExceedTarget => _v(en: 'Saved amount cannot be greater than target amount.', ur: 'Saved amount target amount سے زیادہ نہیں ہو سکتا۔', ar: 'لا يمكن أن يكون المدخر أكبر من الهدف.', fa: 'مبلغ ذخیره‌شده نمی‌تواند بیشتر از مبلغ هدف باشد.', de: 'Gesparter Betrag darf nicht höher als Zielbetrag sein.', zh: '已储蓄金额不能大于目标金额。', fr: 'Le montant épargné ne peut pas dépasser l’objectif.', es: 'El monto ahorrado no puede superar el objetivo.', tr: 'Birikmiş tutar hedef tutardan büyük olamaz.', hi: 'Saved amount target amount से ज्यादा नहीं हो सकता।');

  String get contributionGreaterThanZero => _v(en: 'Contribution amount must be greater than zero.', ur: 'Contribution amount zero سے زیادہ ہونا چاہیے۔', ar: 'يجب أن تكون المساهمة أكبر من صفر.', fa: 'مبلغ مشارکت باید بیشتر از صفر باشد.', de: 'Beitrag muss größer als null sein.', zh: '存入金额必须大于零。', fr: 'La contribution doit être supérieure à zéro.', es: 'La contribución debe ser mayor que cero.', tr: 'Katkı tutarı sıfırdan büyük olmalı.', hi: 'Contribution amount zero से ज्यादा होना चाहिए।');

  String maximumAllowed(String amount) => _v(en: 'Maximum allowed amount is $amount.', ur: 'Maximum allowed amount $amount ہے۔', ar: 'الحد الأقصى المسموح به هو $amount.', fa: 'حداکثر مبلغ مجاز $amount است.', de: 'Maximal erlaubter Betrag ist $amount.', zh: '最大允许金额为 $amount。', fr: 'Le montant maximum autorisé est $amount.', es: 'El monto máximo permitido es $amount.', tr: 'İzin verilen maksimum tutar $amount.', hi: 'Maximum allowed amount $amount है।');
  String remainingLabel(String amount) => _v(en: 'Remaining: $amount', ur: 'Remaining: $amount', ar: 'المتبقي: $amount', fa: 'باقی‌مانده: $amount', de: 'Verbleibend: $amount', zh: '剩余：$amount', fr: 'Restant : $amount', es: 'Restante: $amount', tr: 'Kalan: $amount', hi: 'Remaining: $amount');

  String get noSavingsGoalsYet => _v(en: 'No savings goals yet', ur: 'ابھی کوئی savings goal نہیں', ar: 'لا توجد أهداف ادخار بعد', fa: 'هنوز هدف پس‌انداز وجود ندارد', de: 'Noch keine Sparziele', zh: '暂无储蓄目标', fr: 'Aucun objectif d’épargne', es: 'Aún no hay metas', tr: 'Henüz tasarruf hedefi yok', hi: 'अभी कोई savings goal नहीं');
  String get emptyGoalsMessage => _v(en: 'Create a savings goal to track progress toward things you want to buy or save for.', ur: 'جو چیز خریدنی یا save کرنی ہے اس کے لیے savings goal بنائیں۔', ar: 'أنشئ هدف ادخار لتتبع تقدمك نحو ما تريد شراءه أو الادخار له.', fa: 'برای چیزهایی که می‌خواهید بخرید یا پس‌انداز کنید، هدف بسازید.', de: 'Erstellen Sie ein Sparziel, um Ihren Fortschritt zu verfolgen.', zh: '创建储蓄目标来跟踪你想购买或储蓄的进度。', fr: 'Créez un objectif pour suivre votre progression.', es: 'Crea una meta para seguir tu progreso.', tr: 'Satın almak veya biriktirmek istediğiniz şeyler için hedef oluşturun.', hi: 'जो चीज खरीदनी या save करनी है उसके लिए savings goal बनाएं।');
  String get createGoal => _v(en: 'Create Goal', ur: 'Goal Create کریں', ar: 'إنشاء هدف', fa: 'ایجاد هدف', de: 'Ziel erstellen', zh: '创建目标', fr: 'Créer un objectif', es: 'Crear meta', tr: 'Hedef Oluştur', hi: 'Goal Create करें');
  String get savingsGoalsFailed => _v(en: 'Savings goals failed to load', ur: 'Savings goals load نہیں ہو سکے', ar: 'فشل تحميل أهداف الادخار', fa: 'اهداف پس‌انداز بارگذاری نشد', de: 'Sparziele konnten nicht geladen werden', zh: '储蓄目标加载失败', fr: 'Échec du chargement des objectifs', es: 'No se pudieron cargar las metas', tr: 'Tasarruf hedefleri yüklenemedi', hi: 'Savings goals load नहीं हुए');

  String get goalCreated => _v(en: 'Savings goal created successfully.', ur: 'Savings goal کامیابی سے create ہو گیا۔', ar: 'تم إنشاء هدف الادخار بنجاح.', fa: 'هدف پس‌انداز با موفقیت ایجاد شد.', de: 'Sparziel erfolgreich erstellt.', zh: '储蓄目标已成功创建。', fr: 'Objectif créé avec succès.', es: 'Meta creada correctamente.', tr: 'Tasarruf hedefi başarıyla oluşturuldu.', hi: 'Savings goal successfully create हो गया।');
  String get goalUpdated => _v(en: 'Savings goal updated successfully.', ur: 'Savings goal کامیابی سے update ہو گیا۔', ar: 'تم تحديث هدف الادخار بنجاح.', fa: 'هدف پس‌انداز با موفقیت به‌روزرسانی شد.', de: 'Sparziel erfolgreich aktualisiert.', zh: '储蓄目标已成功更新。', fr: 'Objectif mis à jour.', es: 'Meta actualizada correctamente.', tr: 'Tasarruf hedefi güncellendi.', hi: 'Savings goal successfully update हो गया।');
  String get contributionAdded => _v(en: 'Contribution added successfully.', ur: 'Contribution کامیابی سے add ہو گئی۔', ar: 'تمت إضافة المساهمة بنجاح.', fa: 'مشارکت با موفقیت اضافه شد.', de: 'Beitrag erfolgreich hinzugefügt.', zh: '存款已成功添加。', fr: 'Contribution ajoutée.', es: 'Contribución añadida.', tr: 'Katkı başarıyla eklendi.', hi: 'Contribution successfully add हो गई।');
  String get deleteGoalQuestion => _v(en: 'Delete Goal?', ur: 'Goal delete کریں؟', ar: 'حذف الهدف؟', fa: 'حذف هدف؟', de: 'Ziel löschen?', zh: '删除目标？', fr: 'Supprimer l’objectif ?', es: '¿Eliminar meta?', tr: 'Hedef silinsin mi?', hi: 'Goal delete करें?');

  String deleteGoalMessage(String title) => _v(
        en: 'This will permanently delete "$title". This action cannot be undone.',
        ur: 'یہ "$title" کو permanently delete کر دے گا۔ یہ action واپس نہیں ہو سکتا۔',
        ar: 'سيؤدي هذا إلى حذف "$title" نهائياً. لا يمكن التراجع عن هذا الإجراء.',
        fa: 'این "$title" را برای همیشه حذف می‌کند. این عمل قابل بازگشت نیست.',
        de: 'Dies löscht "$title" dauerhaft. Diese Aktion kann nicht rückgängig gemacht werden.',
        zh: '这将永久删除“$title”。此操作无法撤销。',
        fr: 'Cela supprimera définitivement "$title". Cette action est irréversible.',
        es: 'Esto eliminará permanentemente "$title". No se puede deshacer.',
        tr: '"$title" kalıcı olarak silinecek. Bu işlem geri alınamaz.',
        hi: 'यह "$title" को permanently delete कर देगा। यह action वापस नहीं होगा।',
      );

  String get goalDeleted => _v(en: 'Savings goal deleted successfully.', ur: 'Savings goal کامیابی سے delete ہو گیا۔', ar: 'تم حذف هدف الادخار بنجاح.', fa: 'هدف پس‌انداز با موفقیت حذف شد.', de: 'Sparziel erfolgreich gelöscht.', zh: '储蓄目标已成功删除。', fr: 'Objectif supprimé avec succès.', es: 'Meta eliminada correctamente.', tr: 'Tasarruf hedefi silindi.', hi: 'Savings goal successfully delete हो गया।');
}
