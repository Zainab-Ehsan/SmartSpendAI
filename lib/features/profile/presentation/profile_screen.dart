import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/providers/auth_providers.dart';
import '../../budget/providers/budget_providers.dart';
import '../../expenses/providers/expense_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  bool _isSendingVerification = false;
  bool _isRefreshingUser = false;
  bool _isSendingPasswordReset = false;

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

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
    super.dispose();
  }

  Future<void> _openEditProfileDialog({
    required String currentName,
    required _ProfileTexts t,
  }) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (context) {
        return _EditProfileDialog(
          initialName: currentName,
          t: t,
        );
      },
    );

    if (updated != true) return;

    try {
      await ref.read(authRepositoryProvider).reloadCurrentUser();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.profileUpdated),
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
    }
  }

  Future<void> _sendVerificationEmail(_ProfileTexts t) async {
    setState(() {
      _isSendingVerification = true;
    });

    try {
      final currentUser = ref.read(firebaseAuthProvider).currentUser;

      if (currentUser == null) {
        throw Exception(t.noAuthenticatedUser);
      }

      await currentUser.sendEmailVerification();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.verificationEmailSent),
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
        _isSendingVerification = false;
      });
    }
  }

  Future<void> _sendPasswordResetLink({
    required String email,
    required _ProfileTexts t,
  }) async {
    if (email.trim().isEmpty || email == t.noEmailAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.noEmailFound),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(t.resetPasswordQuestion),
          content: Text(
            t.passwordResetMessage(email),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.sendLink),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _isSendingPasswordReset = true;
    });

    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(
            email: email,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.passwordResetSent),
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
        _isSendingPasswordReset = false;
      });
    }
  }

  Future<void> _refreshUserStatus(_ProfileTexts t) async {
    setState(() {
      _isRefreshingUser = true;
    });

    try {
      await ref.read(authRepositoryProvider).reloadCurrentUser();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.accountStatusRefreshed),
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
        _isRefreshingUser = false;
      });
    }
  }

  Future<void> _logout() async {
    await ref.read(authRepositoryProvider).logout();

    if (mounted) {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _ProfileTexts(languageCode);

    final user = ref.watch(firebaseAuthProvider).currentUser;
    final summaryAsync = ref.watch(displayMonthSummaryProvider);
    final budgetStatus = ref.watch(budgetStatusProvider);

    final rawName = user?.displayName?.trim();

    final displayName = rawName == null || rawName.isEmpty
        ? t.smartSpendUser
        : rawName;

    final editableName = rawName == null || rawName.isEmpty ? '' : rawName;

    final email = user?.email ?? t.noEmailAvailable;
    final photoUrl = user?.photoURL;
    final emailVerified = user?.emailVerified ?? false;

    final isPasswordUser = user?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ??
        false;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.profile),
        actions: [
          IconButton(
            tooltip: t.editProfile,
            onPressed: () {
              _openEditProfileDialog(
                currentName: editableName,
                t: t,
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: t.settings,
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentMonthExpensesProvider);
            ref.invalidate(currentMonthSummaryProvider);
            ref.invalidate(displayMonthSummaryProvider);
            ref.invalidate(currentMonthBudgetProvider);
            ref.invalidate(budgetStatusProvider);

            await _refreshUserStatus(t);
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
                          _ProfileHeaderCard(
                            displayName: displayName,
                            email: email,
                            photoUrl: photoUrl,
                            emailVerified: emailVerified,
                            onEditProfile: () {
                              _openEditProfileDialog(
                                currentName: editableName,
                                t: t,
                              );
                            },
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          summaryAsync.when(
                            loading: () => _MonthlyOverviewCard.loading(t: t),
                            error: (_, __) => _MonthlyOverviewCard.error(t: t),
                            data: (summary) {
                              return _MonthlyOverviewCard(
                                income: summary.income,
                                expense: summary.expense,
                                balance: summary.balance,
                                currency: summary.currency,
                                isLoading: summary.isLoading,
                                hasError: summary.hasError,
                                t: t,
                              );
                            },
                          ),

                          const SizedBox(height: 16),

                          _BudgetProfileCard(
                            status: budgetStatus,
                            onTap: () => context.push(AppRoutes.budget),
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _QuickLinksCard(
                            onHistoryTap: () => context.push(AppRoutes.expenseHistory),
                            onAnalyticsTap: () => context.push(AppRoutes.analytics),
                            onCurrencyTap: () => context.push(AppRoutes.currencyExchange),
                            onBudgetTap: () => context.push(AppRoutes.budget),
                            onSettingsTap: () => context.push(AppRoutes.settings),
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _SecurityCard(
                            email: email,
                            emailVerified: emailVerified,
                            isPasswordUser: isPasswordUser,
                            isSendingVerification: _isSendingVerification,
                            isRefreshingUser: _isRefreshingUser,
                            isSendingPasswordReset: _isSendingPasswordReset,
                            onSendVerification: () => _sendVerificationEmail(t),
                            onRefreshStatus: () => _refreshUserStatus(t),
                            onSendPasswordReset: () {
                              _sendPasswordResetLink(
                                email: email,
                                t: t,
                              );
                            },
                            t: t,
                          ),

                          const SizedBox(height: 16),

                          _LogoutCard(
                            onLogout: _logout,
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

class _EditProfileDialog extends ConsumerStatefulWidget {
  final String initialName;
  final _ProfileTexts t;

  const _EditProfileDialog({
    required this.initialName,
    required this.t,
  });

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  late final TextEditingController _nameController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.initialName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.t.enterName),
        ),
      );
      return;
    }

    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.t.nameTooShort),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref.read(authRepositoryProvider).updateDisplayName(
            name: name,
          );

      await ref.read(authRepositoryProvider).reloadCurrentUser();

      if (!mounted) return;

      Navigator.pop(context, true);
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
    return AlertDialog(
      title: Text(widget.t.editProfile),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor:
                Theme.of(context).colorScheme.primary.withOpacity(0.12),
            child: Icon(
              Icons.person_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 36,
            ),
          ),

          const SizedBox(height: 18),

          TextField(
            controller: _nameController,
            autofocus: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [
              AutofillHints.name,
            ],
            onSubmitted: (_) {
              if (!_isSaving) {
                _save();
              }
            },
            decoration: InputDecoration(
              labelText: widget.t.displayName,
              hintText: widget.t.enterYourName,
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            widget.t.nameProfileMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: Text(widget.t.cancel),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox(
                  height: 17,
                  width: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_isSaving ? widget.t.saving : widget.t.save),
        ),
      ],
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final String displayName;
  final String email;
  final String? photoUrl;
  final bool emailVerified;
  final VoidCallback onEditProfile;
  final _ProfileTexts t;

  const _ProfileHeaderCard({
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.emailVerified,
    required this.onEditProfile,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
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
            color: colorScheme.primary.withOpacity(0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white.withOpacity(0.20),
            backgroundImage: photoUrl == null || photoUrl!.isEmpty
                ? null
                : NetworkImage(photoUrl!),
            child: photoUrl == null || photoUrl!.isEmpty
                ? const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 38,
                  )
                : null,
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        t.smartSpendMember,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
                            emailVerified
                                ? Icons.verified_rounded
                                : Icons.warning_amber_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            emailVerified ? t.verified : t.unverified,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                SizedBox(
                  height: 38,
                  child: TextButton.icon(
                    onPressed: onEditProfile,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withOpacity(0.16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                    ),
                    label: Text(
                      t.editProfile,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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

class _MonthlyOverviewCard extends StatelessWidget {
  final double income;
  final double expense;
  final double balance;
  final String currency;
  final bool isLoading;
  final bool hasError;
  final _ProfileTexts t;

  const _MonthlyOverviewCard({
    required this.income,
    required this.expense,
    required this.balance,
    required this.currency,
    required this.isLoading,
    required this.hasError,
    required this.t,
  });

  const _MonthlyOverviewCard.loading({
    required this.t,
  })  : income = 0,
        expense = 0,
        balance = 0,
        currency = 'PKR',
        isLoading = true,
        hasError = false;

  const _MonthlyOverviewCard.error({
    required this.t,
  })  : income = 0,
        expense = 0,
        balance = 0,
        currency = 'PKR',
        isLoading = false,
        hasError = true;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return AppCard(
        child: Row(
          children: [
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 14),
            Text(t.loadingMonthlyOverview),
          ],
        ),
      );
    }

    if (hasError) {
      return AppCard(
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(t.monthlyOverviewError),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.thisMonth,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  currency,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            t.monthlySnapshot,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _MiniMoneyStat(
                  title: t.income,
                  value: CurrencyFormatter.format(
                    income,
                    symbol: currency,
                  ),
                  icon: Icons.arrow_downward_rounded,
                  color: const Color(0xFF16A34A),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _MiniMoneyStat(
                  title: t.expense,
                  value: CurrencyFormatter.format(
                    expense,
                    symbol: currency,
                  ),
                  icon: Icons.arrow_upward_rounded,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _BalanceRow(
            balance: balance,
            currency: currency,
            t: t,
          ),
        ],
      ),
    );
  }
}

class _MiniMoneyStat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniMoneyStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  final double balance;
  final String currency;
  final _ProfileTexts t;

  const _BalanceRow({
    required this.balance,
    required this.currency,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = balance >= 0;

    final color = isPositive
        ? const Color(0xFF16A34A)
        : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            isPositive
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            color: color,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              t.monthlyBalance,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),

          Text(
            CurrencyFormatter.format(
              balance,
              symbol: currency,
            ),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetProfileCard extends StatelessWidget {
  final BudgetStatus status;
  final VoidCallback onTap;
  final _ProfileTexts t;

  const _BudgetProfileCard({
    required this.status,
    required this.onTap,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    if (status.isLoading) {
      return AppCard(
        child: Row(
          children: [
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 14),
            Text(t.loadingBudgetStatus),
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
                t.budgetLoadError,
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

    String title = t.noBudgetSet;
    String subtitle = t.tapToCreateBudget;
    IconData icon = Icons.savings_outlined;
    Color color = Theme.of(context).colorScheme.primary;

    if (status.hasBudget) {
      title = t.budgetActive;
      subtitle =
          '${(status.usedRatio * 100).toStringAsFixed(0)}% ${t.used} • ${CurrencyFormatter.format(status.remaining, symbol: status.currency)} ${t.remaining}';
      icon = Icons.savings_rounded;
      color = const Color(0xFF16A34A);

      if (status.isNearLimit) {
        title = t.nearBudgetLimit;
        icon = Icons.warning_amber_rounded;
        color = const Color(0xFFF59E0B);
      }

      if (status.isOverLimit) {
        title = t.budgetExceeded;
        icon = Icons.warning_rounded;
        color = const Color(0xFFEF4444);
      }
    }

    return AppCard(
      onTap: onTap,
      child: Row(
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
                  subtitle,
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
}

class _QuickLinksCard extends StatelessWidget {
  final VoidCallback onHistoryTap;
  final VoidCallback onAnalyticsTap;
  final VoidCallback onCurrencyTap;
  final VoidCallback onBudgetTap;
  final VoidCallback onSettingsTap;
  final _ProfileTexts t;

  const _QuickLinksCard({
    required this.onHistoryTap,
    required this.onAnalyticsTap,
    required this.onCurrencyTap,
    required this.onBudgetTap,
    required this.onSettingsTap,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.quickLinks,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 12),

          _ProfileLinkTile(
            title: t.transactionHistory,
            subtitle: t.transactionHistorySubtitle,
            icon: Icons.history_rounded,
            onTap: onHistoryTap,
          ),

          _ProfileLinkTile(
            title: t.analytics,
            subtitle: t.analyticsSubtitle,
            icon: Icons.analytics_outlined,
            onTap: onAnalyticsTap,
          ),

          _ProfileLinkTile(
            title: t.currencyRates,
            subtitle: t.currencyRatesSubtitle,
            icon: Icons.currency_exchange_rounded,
            onTap: onCurrencyTap,
          ),

          _ProfileLinkTile(
            title: t.budget,
            subtitle: t.budgetSubtitle,
            icon: Icons.savings_outlined,
            onTap: onBudgetTap,
          ),

          _ProfileLinkTile(
            title: t.settings,
            subtitle: t.settingsSubtitle,
            icon: Icons.settings_outlined,
            onTap: onSettingsTap,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _ProfileLinkTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool showDivider;

  const _ProfileLinkTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor:
                Theme.of(context).colorScheme.primary.withOpacity(0.10),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}

class _SecurityCard extends StatelessWidget {
  final String email;
  final bool emailVerified;
  final bool isPasswordUser;
  final bool isSendingVerification;
  final bool isRefreshingUser;
  final bool isSendingPasswordReset;
  final VoidCallback onSendVerification;
  final VoidCallback onRefreshStatus;
  final VoidCallback onSendPasswordReset;
  final _ProfileTexts t;

  const _SecurityCard({
    required this.email,
    required this.emailVerified,
    required this.isPasswordUser,
    required this.isSendingVerification,
    required this.isRefreshingUser,
    required this.isSendingPasswordReset,
    required this.onSendVerification,
    required this.onRefreshStatus,
    required this.onSendPasswordReset,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor =
        emailVerified ? const Color(0xFF16A34A) : const Color(0xFFF59E0B);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.security,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            t.securitySubtitle,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withOpacity(0.12),
                child: Icon(
                  emailVerified
                      ? Icons.verified_rounded
                      : Icons.mark_email_unread_outlined,
                  color: statusColor,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      emailVerified ? t.emailVerified : t.emailNotVerified,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (!emailVerified && isPasswordUser) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: isSendingVerification ? null : onSendVerification,
                icon: isSendingVerification
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  isSendingVerification
                      ? t.sending
                      : t.sendVerificationEmail,
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],

          if (isPasswordUser) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed:
                    isSendingPasswordReset ? null : onSendPasswordReset,
                icon: isSendingPasswordReset
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_reset_rounded),
                label: Text(
                  isSendingPasswordReset
                      ? t.sendingResetLink
                      : t.sendPasswordResetLink,
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: isRefreshingUser ? null : onRefreshStatus,
              icon: isRefreshingUser
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: Text(
                isRefreshingUser ? t.refreshing : t.refreshStatus,
              ),
            ),
          ),

          if (!isPasswordUser) ...[
            const SizedBox(height: 12),
            Text(
              t.socialSignInMessage,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LogoutCard extends StatelessWidget {
  final Future<void> Function() onLogout;
  final _ProfileTexts t;

  const _LogoutCard({
    required this.onLogout,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () async {
        final shouldLogout = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: Text(t.logoutQuestion),
              content: Text(
                t.logoutMessage,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(t.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(t.logout),
                ),
              ],
            );
          },
        );

        if (shouldLogout == true) {
          await onLogout();
        }
      },
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFFFE4E6),
            child: Icon(
              Icons.logout_rounded,
              color: Color(0xFFEF4444),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              t.logout,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFFEF4444),
          ),
        ],
      ),
    );
  }
}

class _ProfileTexts {
  final String code;

  const _ProfileTexts(this.code);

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

  String get editProfile => _v(
        en: 'Edit Profile',
        ur: 'پروفائل ایڈٹ کریں',
        ar: 'تعديل الملف الشخصي',
        fa: 'ویرایش پروفایل',
        de: 'Profil bearbeiten',
        zh: '编辑个人资料',
        fr: 'Modifier le profil',
        es: 'Editar perfil',
        tr: 'Profili Düzenle',
        hi: 'प्रोफ़ाइल एडिट करें',
      );

  String get settings => _v(
        en: 'Settings',
        ur: 'سیٹنگز',
        ar: 'الإعدادات',
        fa: 'تنظیمات',
        de: 'Einstellungen',
        zh: '设置',
        fr: 'Paramètres',
        es: 'Configuración',
        tr: 'Ayarlar',
        hi: 'सेटिंग्स',
      );

  String get smartSpendUser => _v(
        en: 'SmartSpend User',
        ur: 'SmartSpend صارف',
        ar: 'مستخدم SmartSpend',
        fa: 'کاربر SmartSpend',
        de: 'SmartSpend-Nutzer',
        zh: 'SmartSpend 用户',
        fr: 'Utilisateur SmartSpend',
        es: 'Usuario de SmartSpend',
        tr: 'SmartSpend Kullanıcısı',
        hi: 'SmartSpend उपयोगकर्ता',
      );

  String get smartSpendMember => _v(
        en: 'SmartSpend AI Member',
        ur: 'SmartSpend AI ممبر',
        ar: 'عضو SmartSpend AI',
        fa: 'عضو SmartSpend AI',
        de: 'SmartSpend AI Mitglied',
        zh: 'SmartSpend AI 会员',
        fr: 'Membre SmartSpend AI',
        es: 'Miembro de SmartSpend AI',
        tr: 'SmartSpend AI Üyesi',
        hi: 'SmartSpend AI सदस्य',
      );

  String get verified => _v(
        en: 'Verified',
        ur: 'ویریفائیڈ',
        ar: 'موثق',
        fa: 'تأیید شده',
        de: 'Verifiziert',
        zh: '已验证',
        fr: 'Vérifié',
        es: 'Verificado',
        tr: 'Doğrulandı',
        hi: 'सत्यापित',
      );

  String get unverified => _v(
        en: 'Unverified',
        ur: 'غیر ویریفائیڈ',
        ar: 'غير موثق',
        fa: 'تأیید نشده',
        de: 'Nicht verifiziert',
        zh: '未验证',
        fr: 'Non vérifié',
        es: 'No verificado',
        tr: 'Doğrulanmadı',
        hi: 'असत्यापित',
      );

  String get noEmailAvailable => _v(
        en: 'No email available',
        ur: 'کوئی email دستیاب نہیں',
        ar: 'لا يوجد بريد إلكتروني',
        fa: 'ایمیلی موجود نیست',
        de: 'Keine E-Mail verfügbar',
        zh: '无可用邮箱',
        fr: 'Aucun e-mail disponible',
        es: 'No hay correo disponible',
        tr: 'E-posta yok',
        hi: 'कोई email उपलब्ध नहीं',
      );

  String get profileUpdated => _v(
        en: 'Profile updated successfully.',
        ur: 'پروفائل کامیابی سے اپڈیٹ ہو گیا۔',
        ar: 'تم تحديث الملف الشخصي بنجاح.',
        fa: 'پروفایل با موفقیت به‌روزرسانی شد.',
        de: 'Profil erfolgreich aktualisiert.',
        zh: '个人资料已成功更新。',
        fr: 'Profil mis à jour avec succès.',
        es: 'Perfil actualizado correctamente.',
        tr: 'Profil başarıyla güncellendi.',
        hi: 'प्रोफ़ाइल सफलतापूर्वक अपडेट हो गई।',
      );

  String get noAuthenticatedUser => _v(
        en: 'No authenticated user found.',
        ur: 'کوئی authenticated user نہیں ملا۔',
        ar: 'لم يتم العثور على مستخدم مسجل.',
        fa: 'کاربر احراز هویت‌شده یافت نشد.',
        de: 'Kein authentifizierter Nutzer gefunden.',
        zh: '未找到已认证用户。',
        fr: 'Aucun utilisateur authentifié trouvé.',
        es: 'No se encontró usuario autenticado.',
        tr: 'Kimliği doğrulanmış kullanıcı bulunamadı.',
        hi: 'कोई authenticated user नहीं मिला।',
      );

  String get verificationEmailSent => _v(
        en: 'Verification email sent. Please check your inbox.',
        ur: 'Verification email بھیج دی گئی۔ براہ کرم inbox چیک کریں۔',
        ar: 'تم إرسال بريد التحقق. يرجى فحص صندوق الوارد.',
        fa: 'ایمیل تأیید ارسال شد. صندوق ورودی را بررسی کنید.',
        de: 'Bestätigungs-E-Mail gesendet. Prüfen Sie Ihren Posteingang.',
        zh: '验证邮件已发送。请检查收件箱。',
        fr: 'E-mail de vérification envoyé. Vérifiez votre boîte.',
        es: 'Correo de verificación enviado. Revisa tu bandeja.',
        tr: 'Doğrulama e-postası gönderildi. Gelen kutunuzu kontrol edin.',
        hi: 'Verification email भेज दी गई। Inbox check करें।',
      );

  String get noEmailFound => _v(
        en: 'No email address found for this account.',
        ur: 'اس account کے لیے کوئی email address نہیں ملا۔',
        ar: 'لم يتم العثور على بريد إلكتروني لهذا الحساب.',
        fa: 'برای این حساب آدرس ایمیلی یافت نشد.',
        de: 'Keine E-Mail-Adresse für dieses Konto gefunden.',
        zh: '未找到此账户的邮箱地址。',
        fr: 'Aucune adresse e-mail trouvée pour ce compte.',
        es: 'No se encontró correo para esta cuenta.',
        tr: 'Bu hesap için e-posta bulunamadı.',
        hi: 'इस account के लिए कोई email address नहीं मिला।',
      );

  String get resetPasswordQuestion => _v(
        en: 'Reset Password?',
        ur: 'Password reset کریں؟',
        ar: 'إعادة تعيين كلمة المرور؟',
        fa: 'بازنشانی رمز عبور؟',
        de: 'Passwort zurücksetzen?',
        zh: '重置密码？',
        fr: 'Réinitialiser le mot de passe ?',
        es: '¿Restablecer contraseña?',
        tr: 'Şifre sıfırlansın mı?',
        hi: 'Password reset करें?',
      );

  String passwordResetMessage(String email) => _v(
        en: 'A password reset link will be sent to:\n\n$email',
        ur: 'Password reset link اس email پر بھیجا جائے گا:\n\n$email',
        ar: 'سيتم إرسال رابط إعادة تعيين كلمة المرور إلى:\n\n$email',
        fa: 'لینک بازنشانی رمز عبور به این ایمیل ارسال می‌شود:\n\n$email',
        de: 'Ein Link zum Zurücksetzen wird gesendet an:\n\n$email',
        zh: '密码重置链接将发送到：\n\n$email',
        fr: 'Un lien de réinitialisation sera envoyé à :\n\n$email',
        es: 'Se enviará un enlace de restablecimiento a:\n\n$email',
        tr: 'Şifre sıfırlama bağlantısı şu adrese gönderilecek:\n\n$email',
        hi: 'Password reset link इस email पर भेजा जाएगा:\n\n$email',
      );

  String get passwordResetSent => _v(
        en: 'Password reset link sent. Please check your inbox.',
        ur: 'Password reset link بھیج دیا گیا۔ Inbox چیک کریں۔',
        ar: 'تم إرسال رابط إعادة تعيين كلمة المرور. يرجى فحص البريد.',
        fa: 'لینک بازنشانی رمز ارسال شد. صندوق ورودی را بررسی کنید.',
        de: 'Link zum Zurücksetzen gesendet. Prüfen Sie Ihren Posteingang.',
        zh: '密码重置链接已发送。请检查收件箱。',
        fr: 'Lien de réinitialisation envoyé. Vérifiez votre boîte.',
        es: 'Enlace enviado. Revisa tu bandeja.',
        tr: 'Şifre sıfırlama bağlantısı gönderildi.',
        hi: 'Password reset link भेज दिया गया। Inbox check करें।',
      );

  String get accountStatusRefreshed => _v(
        en: 'Account status refreshed.',
        ur: 'Account status refresh ہو گیا۔',
        ar: 'تم تحديث حالة الحساب.',
        fa: 'وضعیت حساب تازه‌سازی شد.',
        de: 'Kontostatus aktualisiert.',
        zh: '账户状态已刷新。',
        fr: 'Statut du compte actualisé.',
        es: 'Estado de cuenta actualizado.',
        tr: 'Hesap durumu yenilendi.',
        hi: 'Account status refresh हो गया।',
      );

  String get displayName => _v(
        en: 'Display Name',
        ur: 'Display Name',
        ar: 'اسم العرض',
        fa: 'نام نمایشی',
        de: 'Anzeigename',
        zh: '显示名称',
        fr: 'Nom affiché',
        es: 'Nombre visible',
        tr: 'Görünen Ad',
        hi: 'Display Name',
      );

  String get enterYourName => _v(
        en: 'Enter your name',
        ur: 'اپنا نام درج کریں',
        ar: 'أدخل اسمك',
        fa: 'نام خود را وارد کنید',
        de: 'Geben Sie Ihren Namen ein',
        zh: '输入你的姓名',
        fr: 'Entrez votre nom',
        es: 'Introduce tu nombre',
        tr: 'Adınızı girin',
        hi: 'अपना नाम दर्ज करें',
      );

  String get nameProfileMessage => _v(
        en: 'This name will appear on your SmartSpend AI profile.',
        ur: 'یہ نام آپ کے SmartSpend AI profile پر نظر آئے گا۔',
        ar: 'سيظهر هذا الاسم في ملفك الشخصي على SmartSpend AI.',
        fa: 'این نام در پروفایل SmartSpend AI شما نمایش داده می‌شود.',
        de: 'Dieser Name erscheint in Ihrem SmartSpend AI Profil.',
        zh: '此名称将显示在你的 SmartSpend AI 个人资料中。',
        fr: 'Ce nom apparaîtra sur votre profil SmartSpend AI.',
        es: 'Este nombre aparecerá en tu perfil de SmartSpend AI.',
        tr: 'Bu ad SmartSpend AI profilinizde görünecek.',
        hi: 'यह नाम आपके SmartSpend AI profile पर दिखेगा।',
      );

  String get enterName => _v(
        en: 'Please enter your name.',
        ur: 'براہ کرم اپنا نام درج کریں۔',
        ar: 'يرجى إدخال اسمك.',
        fa: 'لطفاً نام خود را وارد کنید.',
        de: 'Bitte geben Sie Ihren Namen ein.',
        zh: '请输入你的姓名。',
        fr: 'Veuillez entrer votre nom.',
        es: 'Introduce tu nombre.',
        tr: 'Lütfen adınızı girin.',
        hi: 'कृपया अपना नाम दर्ज करें।',
      );

  String get nameTooShort => _v(
        en: 'Name must be at least 2 characters.',
        ur: 'Name کم از کم 2 characters کا ہونا چاہیے۔',
        ar: 'يجب أن يتكون الاسم من حرفين على الأقل.',
        fa: 'نام باید حداقل ۲ کاراکتر باشد.',
        de: 'Der Name muss mindestens 2 Zeichen haben.',
        zh: '姓名至少需要 2 个字符。',
        fr: 'Le nom doit contenir au moins 2 caractères.',
        es: 'El nombre debe tener al menos 2 caracteres.',
        tr: 'Ad en az 2 karakter olmalıdır.',
        hi: 'Name कम से कम 2 characters का होना चाहिए।',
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

  String get save => _v(
        en: 'Save',
        ur: 'محفوظ کریں',
        ar: 'حفظ',
        fa: 'ذخیره',
        de: 'Speichern',
        zh: '保存',
        fr: 'Enregistrer',
        es: 'Guardar',
        tr: 'Kaydet',
        hi: 'सेव करें',
      );

  String get saving => _v(
        en: 'Saving...',
        ur: 'محفوظ ہو رہا ہے...',
        ar: 'جارٍ الحفظ...',
        fa: 'در حال ذخیره...',
        de: 'Speichern...',
        zh: '正在保存...',
        fr: 'Enregistrement...',
        es: 'Guardando...',
        tr: 'Kaydediliyor...',
        hi: 'सेव हो रहा है...',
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

  String get loadingMonthlyOverview => _v(
        en: 'Loading monthly overview...',
        ur: 'Monthly overview لوڈ ہو رہا ہے...',
        ar: 'جارٍ تحميل النظرة الشهرية...',
        fa: 'در حال بارگذاری نمای ماهانه...',
        de: 'Monatsübersicht wird geladen...',
        zh: '正在加载月度概览...',
        fr: 'Chargement de l’aperçu mensuel...',
        es: 'Cargando resumen mensual...',
        tr: 'Aylık genel bakış yükleniyor...',
        hi: 'Monthly overview लोड हो रहा है...',
      );

  String get monthlyOverviewError => _v(
        en: 'Could not load monthly overview.',
        ur: 'Monthly overview لوڈ نہیں ہو سکا۔',
        ar: 'تعذر تحميل النظرة الشهرية.',
        fa: 'نمای ماهانه بارگذاری نشد.',
        de: 'Monatsübersicht konnte nicht geladen werden.',
        zh: '无法加载月度概览。',
        fr: 'Impossible de charger l’aperçu mensuel.',
        es: 'No se pudo cargar el resumen mensual.',
        tr: 'Aylık genel bakış yüklenemedi.',
        hi: 'Monthly overview लोड नहीं हुआ।',
      );

  String get monthlySnapshot => _v(
        en: 'Your financial snapshot for the current month.',
        ur: 'Current month کے لیے آپ کا financial snapshot۔',
        ar: 'لقطة مالية للشهر الحالي.',
        fa: 'نمای مالی شما برای ماه جاری.',
        de: 'Ihre Finanzübersicht für den aktuellen Monat.',
        zh: '你当前月份的财务快照。',
        fr: 'Votre aperçu financier du mois en cours.',
        es: 'Tu resumen financiero del mes actual.',
        tr: 'Mevcut ay için finansal özetiniz.',
        hi: 'Current month के लिए आपका financial snapshot।',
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

  String get loadingBudgetStatus => _v(
        en: 'Loading budget status...',
        ur: 'Budget status لوڈ ہو رہا ہے...',
        ar: 'جارٍ تحميل حالة الميزانية...',
        fa: 'در حال بارگذاری وضعیت بودجه...',
        de: 'Budgetstatus wird geladen...',
        zh: '正在加载预算状态...',
        fr: 'Chargement du budget...',
        es: 'Cargando estado del presupuesto...',
        tr: 'Bütçe durumu yükleniyor...',
        hi: 'Budget status लोड हो रहा है...',
      );

  String get budgetLoadError => _v(
        en: 'Could not load budget. Tap to open Budget.',
        ur: 'Budget لوڈ نہیں ہو سکا۔ Budget کھولنے کے لیے tap کریں۔',
        ar: 'تعذر تحميل الميزانية. اضغط لفتح الميزانية.',
        fa: 'بودجه بارگذاری نشد. برای باز کردن بودجه ضربه بزنید.',
        de: 'Budget konnte nicht geladen werden. Tippen zum Öffnen.',
        zh: '无法加载预算。点击打开预算。',
        fr: 'Impossible de charger le budget. Appuyez pour ouvrir.',
        es: 'No se pudo cargar el presupuesto. Toca para abrir.',
        tr: 'Bütçe yüklenemedi. Açmak için dokunun.',
        hi: 'Budget लोड नहीं हुआ। खोलने के लिए tap करें।',
      );

  String get noBudgetSet => _v(
        en: 'No budget set',
        ur: 'Budget set نہیں',
        ar: 'لا توجد ميزانية',
        fa: 'بودجه تنظیم نشده',
        de: 'Kein Budget festgelegt',
        zh: '未设置预算',
        fr: 'Aucun budget défini',
        es: 'Sin presupuesto',
        tr: 'Bütçe yok',
        hi: 'Budget set नहीं',
      );

  String get tapToCreateBudget => _v(
        en: 'Tap to create your monthly spending limit.',
        ur: 'Monthly spending limit بنانے کے لیے tap کریں۔',
        ar: 'اضغط لإنشاء حد إنفاق شهري.',
        fa: 'برای ایجاد محدودیت هزینه ماهانه ضربه بزنید.',
        de: 'Tippen Sie, um Ihr Monatslimit zu erstellen.',
        zh: '点击创建月度支出限额。',
        fr: 'Appuyez pour créer votre limite mensuelle.',
        es: 'Toca para crear tu límite mensual.',
        tr: 'Aylık harcama limiti oluşturmak için dokunun.',
        hi: 'Monthly spending limit बनाने के लिए tap करें।',
      );

  String get budgetActive => _v(
        en: 'Budget active',
        ur: 'Budget active ہے',
        ar: 'الميزانية نشطة',
        fa: 'بودجه فعال است',
        de: 'Budget aktiv',
        zh: '预算已启用',
        fr: 'Budget actif',
        es: 'Presupuesto activo',
        tr: 'Bütçe aktif',
        hi: 'Budget active है',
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

  String get nearBudgetLimit => _v(
        en: 'Near budget limit',
        ur: 'Budget limit کے قریب',
        ar: 'قريب من حد الميزانية',
        fa: 'نزدیک حد بودجه',
        de: 'Nahe am Budgetlimit',
        zh: '接近预算限额',
        fr: 'Proche de la limite',
        es: 'Cerca del límite',
        tr: 'Bütçe limitine yakın',
        hi: 'Budget limit के करीब',
      );

  String get budgetExceeded => _v(
        en: 'Budget exceeded',
        ur: 'Budget exceed ہو گیا',
        ar: 'تم تجاوز الميزانية',
        fa: 'بودجه رد شد',
        de: 'Budget überschritten',
        zh: '超出预算',
        fr: 'Budget dépassé',
        es: 'Presupuesto excedido',
        tr: 'Bütçe aşıldı',
        hi: 'Budget exceed हो गया',
      );

  String get quickLinks => _v(
        en: 'Quick Links',
        ur: 'Quick Links',
        ar: 'روابط سريعة',
        fa: 'لینک‌های سریع',
        de: 'Schnellzugriffe',
        zh: '快捷链接',
        fr: 'Liens rapides',
        es: 'Accesos rápidos',
        tr: 'Hızlı Bağlantılar',
        hi: 'Quick Links',
      );

  String get transactionHistory => _v(
        en: 'Transaction History',
        ur: 'Transaction History',
        ar: 'سجل المعاملات',
        fa: 'تاریخچه تراکنش‌ها',
        de: 'Transaktionsverlauf',
        zh: '交易历史',
        fr: 'Historique des transactions',
        es: 'Historial de transacciones',
        tr: 'İşlem Geçmişi',
        hi: 'Transaction History',
      );

  String get transactionHistorySubtitle => _v(
        en: 'View, search, edit, or delete records',
        ur: 'Records view، search، edit یا delete کریں',
        ar: 'عرض أو بحث أو تعديل أو حذف السجلات',
        fa: 'مشاهده، جستجو، ویرایش یا حذف رکوردها',
        de: 'Einträge anzeigen, suchen, bearbeiten oder löschen',
        zh: '查看、搜索、编辑或删除记录',
        fr: 'Afficher, rechercher, modifier ou supprimer',
        es: 'Ver, buscar, editar o eliminar registros',
        tr: 'Kayıtları görüntüle, ara, düzenle veya sil',
        hi: 'Records view, search, edit या delete करें',
      );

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

  String get analyticsSubtitle => _v(
        en: 'Review spending insights',
        ur: 'Spending insights review کریں',
        ar: 'راجع رؤى الإنفاق',
        fa: 'بینش‌های هزینه را بررسی کنید',
        de: 'Ausgabeneinblicke prüfen',
        zh: '查看支出洞察',
        fr: 'Examiner les aperçus de dépenses',
        es: 'Revisar insights de gastos',
        tr: 'Harcama içgörülerini incele',
        hi: 'Spending insights review करें',
      );

  String get currencyRates => _v(
        en: 'Currency Rates',
        ur: 'کرنسی ریٹس',
        ar: 'أسعار العملات',
        fa: 'نرخ ارز',
        de: 'Währungskurse',
        zh: '货币汇率',
        fr: 'Taux de change',
        es: 'Tipos de cambio',
        tr: 'Döviz Kurları',
        hi: 'मुद्रा दरें',
      );

  String get currencyRatesSubtitle => _v(
        en: 'Check live exchange rates',
        ur: 'Live exchange rates چیک کریں',
        ar: 'تحقق من أسعار الصرف المباشرة',
        fa: 'نرخ‌های زنده ارز را بررسی کنید',
        de: 'Live-Wechselkurse prüfen',
        zh: '查看实时汇率',
        fr: 'Vérifier les taux en direct',
        es: 'Consultar tipos de cambio',
        tr: 'Canlı döviz kurlarını kontrol et',
        hi: 'Live exchange rates check करें',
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

  String get budgetSubtitle => _v(
        en: 'Manage monthly spending limit',
        ur: 'Monthly spending limit manage کریں',
        ar: 'إدارة حد الإنفاق الشهري',
        fa: 'مدیریت محدودیت هزینه ماهانه',
        de: 'Monatliches Ausgabenlimit verwalten',
        zh: '管理月度支出限额',
        fr: 'Gérer la limite mensuelle',
        es: 'Gestionar límite mensual',
        tr: 'Aylık harcama limitini yönet',
        hi: 'Monthly spending limit manage करें',
      );

  String get settingsSubtitle => _v(
        en: 'Manage app preferences',
        ur: 'App preferences manage کریں',
        ar: 'إدارة تفضيلات التطبيق',
        fa: 'مدیریت ترجیحات برنامه',
        de: 'App-Einstellungen verwalten',
        zh: '管理应用偏好',
        fr: 'Gérer les préférences',
        es: 'Gestionar preferencias',
        tr: 'Uygulama tercihlerini yönet',
        hi: 'App preferences manage करें',
      );

  String get security => _v(
        en: 'Security',
        ur: 'سیکیورٹی',
        ar: 'الأمان',
        fa: 'امنیت',
        de: 'Sicherheit',
        zh: '安全',
        fr: 'Sécurité',
        es: 'Seguridad',
        tr: 'Güvenlik',
        hi: 'सुरक्षा',
      );

  String get securitySubtitle => _v(
        en: 'Protect your account by keeping your email verified and password secure.',
        ur: 'Email verified اور password secure رکھ کر account protect کریں۔',
        ar: 'احمِ حسابك بالحفاظ على توثيق البريد وكلمة المرور آمنة.',
        fa: 'با تأیید ایمیل و امن نگه داشتن رمز، حساب خود را محافظت کنید.',
        de: 'Schützen Sie Ihr Konto mit verifizierter E-Mail und sicherem Passwort.',
        zh: '通过验证邮箱并保护密码来保护账户。',
        fr: 'Protégez votre compte avec un e-mail vérifié et un mot de passe sécurisé.',
        es: 'Protege tu cuenta manteniendo el correo verificado y la contraseña segura.',
        tr: 'E-postanızı doğrulayarak ve şifrenizi güvenli tutarak hesabınızı koruyun.',
        hi: 'Email verified और password secure रखकर account protect करें।',
      );

  String get emailVerified => _v(
        en: 'Email verified',
        ur: 'Email verified ہے',
        ar: 'البريد الإلكتروني موثق',
        fa: 'ایمیل تأیید شده است',
        de: 'E-Mail verifiziert',
        zh: '邮箱已验证',
        fr: 'E-mail vérifié',
        es: 'Correo verificado',
        tr: 'E-posta doğrulandı',
        hi: 'Email verified है',
      );

  String get emailNotVerified => _v(
        en: 'Email not verified',
        ur: 'Email verified نہیں',
        ar: 'البريد الإلكتروني غير موثق',
        fa: 'ایمیل تأیید نشده است',
        de: 'E-Mail nicht verifiziert',
        zh: '邮箱未验证',
        fr: 'E-mail non vérifié',
        es: 'Correo no verificado',
        tr: 'E-posta doğrulanmadı',
        hi: 'Email verified नहीं है',
      );

  String get sending => _v(
        en: 'Sending...',
        ur: 'بھیجا جا رہا ہے...',
        ar: 'جارٍ الإرسال...',
        fa: 'در حال ارسال...',
        de: 'Senden...',
        zh: '正在发送...',
        fr: 'Envoi...',
        es: 'Enviando...',
        tr: 'Gönderiliyor...',
        hi: 'भेजा जा रहा है...',
      );

  String get sendVerificationEmail => _v(
        en: 'Send Verification Email',
        ur: 'Verification Email بھیجیں',
        ar: 'إرسال بريد التحقق',
        fa: 'ارسال ایمیل تأیید',
        de: 'Bestätigungs-E-Mail senden',
        zh: '发送验证邮件',
        fr: 'Envoyer l’e-mail de vérification',
        es: 'Enviar correo de verificación',
        tr: 'Doğrulama E-postası Gönder',
        hi: 'Verification Email भेजें',
      );

  String get sendingResetLink => _v(
        en: 'Sending Reset Link...',
        ur: 'Reset Link بھیجا جا رہا ہے...',
        ar: 'جارٍ إرسال رابط إعادة التعيين...',
        fa: 'در حال ارسال لینک بازنشانی...',
        de: 'Reset-Link wird gesendet...',
        zh: '正在发送重置链接...',
        fr: 'Envoi du lien...',
        es: 'Enviando enlace...',
        tr: 'Sıfırlama bağlantısı gönderiliyor...',
        hi: 'Reset Link भेजा जा रहा है...',
      );

  String get sendPasswordResetLink => _v(
        en: 'Send Password Reset Link',
        ur: 'Password Reset Link بھیجیں',
        ar: 'إرسال رابط إعادة تعيين كلمة المرور',
        fa: 'ارسال لینک بازنشانی رمز عبور',
        de: 'Passwort-Reset-Link senden',
        zh: '发送密码重置链接',
        fr: 'Envoyer le lien de réinitialisation',
        es: 'Enviar enlace de restablecimiento',
        tr: 'Şifre Sıfırlama Bağlantısı Gönder',
        hi: 'Password Reset Link भेजें',
      );

  String get refreshing => _v(
        en: 'Refreshing...',
        ur: 'Refresh ہو رہا ہے...',
        ar: 'جارٍ التحديث...',
        fa: 'در حال تازه‌سازی...',
        de: 'Aktualisieren...',
        zh: '正在刷新...',
        fr: 'Actualisation...',
        es: 'Actualizando...',
        tr: 'Yenileniyor...',
        hi: 'Refresh हो रहा है...',
      );

  String get refreshStatus => _v(
        en: 'Refresh Status',
        ur: 'Status Refresh کریں',
        ar: 'تحديث الحالة',
        fa: 'تازه‌سازی وضعیت',
        de: 'Status aktualisieren',
        zh: '刷新状态',
        fr: 'Actualiser le statut',
        es: 'Actualizar estado',
        tr: 'Durumu Yenile',
        hi: 'Status Refresh करें',
      );

  String get socialSignInMessage => _v(
        en:
            'This account is using a social sign-in provider. Password reset is managed by that provider.',
        ur:
            'یہ account social sign-in provider استعمال کر رہا ہے۔ Password reset وہی provider manage کرتا ہے۔',
        ar:
            'يستخدم هذا الحساب مزود تسجيل دخول اجتماعي. تتم إدارة إعادة تعيين كلمة المرور بواسطة ذلك المزود.',
        fa:
            'این حساب از ارائه‌دهنده ورود اجتماعی استفاده می‌کند. بازنشانی رمز توسط همان ارائه‌دهنده مدیریت می‌شود.',
        de:
            'Dieses Konto nutzt einen Social-Login-Anbieter. Passwort-Reset wird von diesem Anbieter verwaltet.',
        zh: '此账户使用社交登录提供商。密码重置由该提供商管理。',
        fr:
            'Ce compte utilise un fournisseur de connexion sociale. La réinitialisation est gérée par ce fournisseur.',
        es:
            'Esta cuenta usa un proveedor social. El restablecimiento de contraseña lo gestiona ese proveedor.',
        tr:
            'Bu hesap sosyal giriş sağlayıcısı kullanıyor. Şifre sıfırlama o sağlayıcı tarafından yönetilir.',
        hi:
            'यह account social sign-in provider इस्तेमाल करता है। Password reset वही provider manage करता है।',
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

  String get logoutQuestion => _v(
        en: 'Logout?',
        ur: 'Logout کریں؟',
        ar: 'تسجيل الخروج؟',
        fa: 'خروج؟',
        de: 'Abmelden?',
        zh: '退出登录？',
        fr: 'Se déconnecter ?',
        es: '¿Cerrar sesión?',
        tr: 'Çıkış yapılsın mı?',
        hi: 'Logout करें?',
      );

  String get logoutMessage => _v(
        en: 'Are you sure you want to logout from SmartSpend AI?',
        ur: 'کیا آپ واقعی SmartSpend AI سے logout کرنا چاہتے ہیں؟',
        ar: 'هل أنت متأكد أنك تريد تسجيل الخروج من SmartSpend AI؟',
        fa: 'آیا مطمئن هستید که می‌خواهید از SmartSpend AI خارج شوید؟',
        de: 'Möchten Sie sich wirklich von SmartSpend AI abmelden?',
        zh: '你确定要退出 SmartSpend AI 吗？',
        fr: 'Voulez-vous vraiment vous déconnecter de SmartSpend AI ?',
        es: '¿Seguro que quieres cerrar sesión en SmartSpend AI?',
        tr: 'SmartSpend AI’dan çıkış yapmak istediğinize emin misiniz?',
        hi: 'क्या आप सच में SmartSpend AI से logout करना चाहते हैं?',
      );

  String get sendLink => _v(
        en: 'Send Link',
        ur: 'Link بھیجیں',
        ar: 'إرسال الرابط',
        fa: 'ارسال لینک',
        de: 'Link senden',
        zh: '发送链接',
        fr: 'Envoyer le lien',
        es: 'Enviar enlace',
        tr: 'Bağlantı Gönder',
        hi: 'Link भेजें',
      );
}