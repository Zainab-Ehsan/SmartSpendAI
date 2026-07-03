import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../providers/auth_providers.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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
      begin: const Offset(0, 0.04),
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount(_SignupTexts t) async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    ref.read(signupVerificationPendingProvider.notifier).state = true;

    try {
      await ref.read(authRepositoryProvider).registerWithEmail(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      if (!mounted) return;

      final verified = await _showVerificationCard(
        email: _emailController.text.trim(),
        t: t,
      );

      if (!mounted) return;

      if (verified) {
        ref.read(signupVerificationPendingProvider.notifier).state = false;

        await ref.read(authRepositoryProvider).logout();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.emailVerifiedLogin),
          ),
        );

        context.go(AppRoutes.login);
      }
    } catch (e) {
      if (!mounted) return;

      ref.read(signupVerificationPendingProvider.notifier).state = false;

      await ref.read(authRepositoryProvider).logout();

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

  Future<bool> _showVerificationCard({
    required String email,
    required _SignupTexts t,
  }) async {
    Timer? timer;
    bool dialogClosed = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            timer ??= Timer.periodic(
              const Duration(seconds: 3),
              (_) async {
                if (dialogClosed) return;

                try {
                  final verified = await ref
                      .read(authRepositoryProvider)
                      .checkCurrentUserEmailVerified();

                  if (!dialogContext.mounted || dialogClosed) return;

                  if (verified) {
                    dialogClosed = true;
                    timer?.cancel();
                    Navigator.of(dialogContext).pop(true);
                  }
                } catch (_) {
                  // Keep verification card visible while waiting.
                }
              },
            );

            final colorScheme = Theme.of(context).colorScheme;

            return PopScope(
              canPop: false,
              child: Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.all(20),
                child: Container(
                  width: 410,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withOpacity(0.55),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 30,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _VerificationHeroIcon(),

                      const SizedBox(height: 24),

                      Text(
                        t.verifyEmail,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        t.verifyEmailMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: colorScheme.primary.withOpacity(0.18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.alternate_email_rounded,
                              color: colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          backgroundColor:
                              colorScheme.primary.withOpacity(0.12),
                          color: colorScheme.primary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        t.waitingVerification,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(authRepositoryProvider)
                                  .resendVerificationForCurrentUser();

                              if (!dialogContext.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(t.verificationEmailSentAgain),
                                ),
                              );
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e
                                        .toString()
                                        .replaceFirst('Exception: ', ''),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(t.resendEmail),
                        ),
                      ),

                      const SizedBox(height: 14),

                      Text(
                        t.checkSpam,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    timer?.cancel();
    dialogClosed = true;

    return result ?? false;
  }

  Future<void> _continueWithGoogle() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();

      if (!mounted) return;

      context.go(AppRoutes.dashboard);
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

  String? _validateName(String? value, _SignupTexts t) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return t.enterFullName;
    }

    if (name.length < 2) {
      return t.nameTooShort;
    }

    if (name.length > 50) {
      return t.nameTooLong;
    }

    return null;
  }

  String? _validateEmail(String? value, _SignupTexts t) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return t.enterEmail;
    }

    final emailRegex = RegExp(
      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
    );

    if (!emailRegex.hasMatch(email)) {
      return t.validEmail;
    }

    if (email.length > 100) {
      return t.emailTooLong;
    }

    return null;
  }

  String? _validatePassword(String? value, _SignupTexts t) {
    final password = value ?? '';

    if (password.isEmpty) {
      return t.enterPassword;
    }

    if (password.length != 8) {
      return t.passwordExactly8;
    }

    if (password.contains(' ')) {
      return t.passwordNoSpaces;
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return t.addUppercase;
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return t.addLowercase;
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return t.addNumber;
    }

    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\[\]~`]').hasMatch(password)) {
      return t.addSpecialCharacter;
    }

    return null;
  }

  String? _validateConfirmPassword(String? value, _SignupTexts t) {
    if (value == null || value.isEmpty) {
      return t.confirmPasswordRequired;
    }

    if (value != _passwordController.text) {
      return t.passwordsDoNotMatch;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _SignupTexts(languageCode);
    final password = _passwordController.text;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 520,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const _SignupLogo(),

                              const SizedBox(height: 24),

                              _SignupFormCard(
                                formKey: _formKey,
                                nameController: _nameController,
                                emailController: _emailController,
                                passwordController: _passwordController,
                                confirmPasswordController:
                                    _confirmPasswordController,
                                password: password,
                                isLoading: _isLoading,
                                obscurePassword: _obscurePassword,
                                obscureConfirmPassword:
                                    _obscureConfirmPassword,
                                onTogglePassword: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                onToggleConfirmPassword: () {
                                  setState(() {
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword;
                                  });
                                },
                                onCreateAccount: () => _createAccount(t),
                                onGoogle: _continueWithGoogle,
                                onPasswordChanged: (_) {
                                  setState(() {});
                                },
                                validateName: (value) =>
                                    _validateName(value, t),
                                validateEmail: (value) =>
                                    _validateEmail(value, t),
                                validatePassword: (value) =>
                                    _validatePassword(value, t),
                                validateConfirmPassword: (value) =>
                                    _validateConfirmPassword(value, t),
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

class _SignupLogo extends StatelessWidget {
  const _SignupLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 72,
          width: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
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
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Icon(
            Icons.person_add_alt_1_rounded,
            color: Colors.white,
            size: 34,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'SmartSpend AI',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class _SignupFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final String password;
  final bool isLoading;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirmPassword;
  final VoidCallback onCreateAccount;
  final VoidCallback onGoogle;
  final ValueChanged<String> onPasswordChanged;
  final String? Function(String?) validateName;
  final String? Function(String?) validateEmail;
  final String? Function(String?) validatePassword;
  final String? Function(String?) validateConfirmPassword;
  final _SignupTexts t;

  const _SignupFormCard({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.password,
    required this.isLoading,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePassword,
    required this.onToggleConfirmPassword,
    required this.onCreateAccount,
    required this.onGoogle,
    required this.onPasswordChanged,
    required this.validateName,
    required this.validateEmail,
    required this.validatePassword,
    required this.validateConfirmPassword,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.24 : 0.07,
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
            Text(
              t.createAccount,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.7,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              t.signupSubtitle,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 28),

            TextFormField(
              controller: nameController,
              enabled: !isLoading,
              textInputAction: TextInputAction.next,
              maxLength: 50,
              decoration: InputDecoration(
                labelText: t.fullName,
                prefixIcon: const Icon(Icons.person_outline_rounded),
                counterText: '',
              ),
              validator: validateName,
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: emailController,
              enabled: !isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: t.email,
                prefixIcon: const Icon(Icons.email_outlined),
                counterText: '',
              ),
              validator: validateEmail,
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: passwordController,
              enabled: !isLoading,
              obscureText: obscurePassword,
              textInputAction: TextInputAction.next,
              maxLength: 8,
              onChanged: onPasswordChanged,
              decoration: InputDecoration(
                labelText: t.password,
                helperText: t.passwordHelper,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: obscurePassword ? t.showPassword : t.hidePassword,
                  onPressed: isLoading ? null : onTogglePassword,
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: validatePassword,
            ),

            const SizedBox(height: 10),

            _PasswordRules(
              password: password,
              t: t,
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: confirmPasswordController,
              enabled: !isLoading,
              obscureText: obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              maxLength: 8,
              onFieldSubmitted: (_) => onCreateAccount(),
              decoration: InputDecoration(
                labelText: t.confirmPassword,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: obscureConfirmPassword
                      ? t.showPassword
                      : t.hidePassword,
                  onPressed: isLoading ? null : onToggleConfirmPassword,
                  icon: Icon(
                    obscureConfirmPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: validateConfirmPassword,
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: isLoading ? null : onCreateAccount,
                child: isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Text(t.createAccount),
              ),
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : onGoogle,
                icon: const Icon(
                  Icons.g_mobiledata_rounded,
                  size: 30,
                ),
                label: Text(t.continueWithGoogle),
              ),
            ),

            const SizedBox(height: 22),

            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                children: [
                  Text(
                    t.alreadyHaveAccount,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed:
                        isLoading ? null : () => context.go(AppRoutes.login),
                    child: Text(t.login),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerificationHeroIcon extends StatelessWidget {
  const _VerificationHeroIcon();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 96,
      width: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            const Color(0xFF0F766E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: const Icon(
        Icons.mark_email_read_rounded,
        color: Colors.white,
        size: 46,
      ),
    );
  }
}

class _PasswordRules extends StatelessWidget {
  final String password;
  final _SignupTexts t;

  const _PasswordRules({
    required this.password,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final rules = [
      _PasswordRule(
        text: t.ruleExactly8,
        passed: password.length == 8,
      ),
      _PasswordRule(
        text: t.ruleUppercase,
        passed: RegExp(r'[A-Z]').hasMatch(password),
      ),
      _PasswordRule(
        text: t.ruleLowercase,
        passed: RegExp(r'[a-z]').hasMatch(password),
      ),
      _PasswordRule(
        text: t.ruleNumber,
        passed: RegExp(r'[0-9]').hasMatch(password),
      ),
      _PasswordRule(
        text: t.ruleSpecialCharacter,
        passed: RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\[\]~`]')
            .hasMatch(password),
      ),
      _PasswordRule(
        text: t.ruleNoSpaces,
        passed: password.isNotEmpty && !password.contains(' '),
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: rules.map((rule) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: rule.passed
                ? const Color(0xFF16A34A).withOpacity(0.10)
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                rule.passed
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 15,
                color: rule.passed
                    ? const Color(0xFF16A34A)
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                rule.text,
                style: TextStyle(
                  fontSize: 12,
                  color: rule.passed
                      ? const Color(0xFF16A34A)
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _PasswordRule {
  final String text;
  final bool passed;

  const _PasswordRule({
    required this.text,
    required this.passed,
  });
}

class _SignupTexts {
  final String code;

  const _SignupTexts(this.code);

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

  String get createAccount => _v(en: 'Create Account', ur: 'اکاؤنٹ بنائیں', ar: 'إنشاء حساب', fa: 'ایجاد حساب', de: 'Konto erstellen', zh: '创建账户', fr: 'Créer un compte', es: 'Crear cuenta', tr: 'Hesap Oluştur', hi: 'अकाउंट बनाएं');

  String get signupSubtitle => _v(en: 'Email verification is required before you can login.', ur: 'Login سے پہلے email verification ضروری ہے۔', ar: 'يلزم توثيق البريد الإلكتروني قبل تسجيل الدخول.', fa: 'قبل از ورود، تأیید ایمیل لازم است.', de: 'Vor dem Login ist eine E-Mail-Verifizierung erforderlich.', zh: '登录前需要验证邮箱。', fr: 'La vérification de l’e-mail est requise avant la connexion.', es: 'Debes verificar el correo antes de iniciar sesión.', tr: 'Giriş yapmadan önce e-posta doğrulaması gerekir.', hi: 'Login से पहले email verification जरूरी है।');

  String get fullName => _v(en: 'Full Name', ur: 'مکمل نام', ar: 'الاسم الكامل', fa: 'نام کامل', de: 'Vollständiger Name', zh: '全名', fr: 'Nom complet', es: 'Nombre completo', tr: 'Tam Ad', hi: 'पूरा नाम');

  String get email => _v(en: 'Email', ur: 'ای میل', ar: 'البريد الإلكتروني', fa: 'ایمیل', de: 'E-Mail', zh: '邮箱', fr: 'E-mail', es: 'Correo electrónico', tr: 'E-posta', hi: 'ईमेल');

  String get password => _v(en: 'Password', ur: 'پاس ورڈ', ar: 'كلمة المرور', fa: 'رمز عبور', de: 'Passwort', zh: '密码', fr: 'Mot de passe', es: 'Contraseña', tr: 'Şifre', hi: 'पासवर्ड');

  String get confirmPassword => _v(en: 'Confirm Password', ur: 'پاس ورڈ confirm کریں', ar: 'تأكيد كلمة المرور', fa: 'تأیید رمز عبور', de: 'Passwort bestätigen', zh: '确认密码', fr: 'Confirmer le mot de passe', es: 'Confirmar contraseña', tr: 'Şifreyi Onayla', hi: 'पासवर्ड confirm करें');

  String get passwordHelper => _v(en: 'Exactly 8 characters with uppercase, lowercase, number, and special character.', ur: 'Exactly 8 characters: uppercase، lowercase، number اور special character شامل ہوں۔', ar: 'بالضبط 8 أحرف مع حرف كبير وصغير ورقم ورمز خاص.', fa: 'دقیقاً ۸ کاراکتر شامل حرف بزرگ، حرف کوچک، عدد و نماد خاص.', de: 'Genau 8 Zeichen mit Großbuchstaben, Kleinbuchstaben, Zahl und Sonderzeichen.', zh: '正好 8 个字符，包含大写、小写、数字和特殊字符。', fr: 'Exactement 8 caractères avec majuscule, minuscule, chiffre et caractère spécial.', es: 'Exactamente 8 caracteres con mayúscula, minúscula, número y carácter especial.', tr: 'Tam 8 karakter; büyük harf, küçük harf, sayı ve özel karakter içermeli.', hi: 'Exactly 8 characters: uppercase, lowercase, number और special character शामिल हों।');

  String get continueWithGoogle => _v(en: 'Continue with Google', ur: 'Google کے ساتھ continue کریں', ar: 'المتابعة باستخدام Google', fa: 'ادامه با Google', de: 'Mit Google fortfahren', zh: '使用 Google 继续', fr: 'Continuer avec Google', es: 'Continuar con Google', tr: 'Google ile Devam Et', hi: 'Google के साथ जारी रखें');

  String get alreadyHaveAccount => _v(en: 'Already have an account?', ur: 'پہلے سے اکاؤنٹ ہے؟', ar: 'هل لديك حساب بالفعل؟', fa: 'قبلاً حساب دارید؟', de: 'Haben Sie bereits ein Konto?', zh: '已有账户？', fr: 'Vous avez déjà un compte ?', es: '¿Ya tienes una cuenta?', tr: 'Zaten hesabınız var mı?', hi: 'पहले से अकाउंट है?');

  String get login => _v(en: 'Login', ur: 'لاگ اِن', ar: 'تسجيل الدخول', fa: 'ورود', de: 'Anmelden', zh: '登录', fr: 'Connexion', es: 'Iniciar sesión', tr: 'Giriş Yap', hi: 'लॉग इन');

  String get verifyEmail => _v(en: 'Verify your email', ur: 'اپنا email verify کریں', ar: 'تحقق من بريدك الإلكتروني', fa: 'ایمیل خود را تأیید کنید', de: 'Bestätigen Sie Ihre E-Mail', zh: '验证你的邮箱', fr: 'Vérifiez votre e-mail', es: 'Verifica tu correo', tr: 'E-postanızı Doğrulayın', hi: 'अपना email verify करें');

  String get verifyEmailMessage => _v(en: 'We sent a verification link to your email. Please open your inbox and click the link to continue.', ur: 'ہم نے آپ کے email پر verification link بھیجا ہے۔ Continue کرنے کے لیے inbox کھول کر link پر click کریں۔', ar: 'أرسلنا رابط تحقق إلى بريدك الإلكتروني. افتح البريد واضغط الرابط للمتابعة.', fa: 'لینک تأیید به ایمیل شما ارسال شد. صندوق ورودی را باز کرده و روی لینک کلیک کنید.', de: 'Wir haben einen Bestätigungslink an Ihre E-Mail gesendet. Öffnen Sie den Posteingang und klicken Sie auf den Link.', zh: '我们已向你的邮箱发送验证链接。请打开收件箱并点击链接继续。', fr: 'Nous avons envoyé un lien de vérification. Ouvrez votre boîte mail et cliquez sur le lien.', es: 'Enviamos un enlace de verificación a tu correo. Abre tu bandeja y haz clic en el enlace.', tr: 'E-postanıza doğrulama bağlantısı gönderdik. Devam etmek için gelen kutunuzu açıp bağlantıya tıklayın.', hi: 'हमने आपके email पर verification link भेजा है। Continue करने के लिए inbox खोलकर link पर click करें।');

  String get waitingVerification => _v(en: 'Waiting for verification...', ur: 'Verification کا انتظار ہو رہا ہے...', ar: 'بانتظار التحقق...', fa: 'در انتظار تأیید...', de: 'Warten auf Bestätigung...', zh: '正在等待验证...', fr: 'En attente de vérification...', es: 'Esperando verificación...', tr: 'Doğrulama bekleniyor...', hi: 'Verification का इंतजार हो रहा है...');

  String get resendEmail => _v(en: 'Resend Email', ur: 'Email دوبارہ بھیجیں', ar: 'إعادة إرسال البريد', fa: 'ارسال دوباره ایمیل', de: 'E-Mail erneut senden', zh: '重新发送邮件', fr: 'Renvoyer l’e-mail', es: 'Reenviar correo', tr: 'E-postayı Tekrar Gönder', hi: 'Email दोबारा भेजें');

  String get checkSpam => _v(en: 'If you do not see the email, check Spam or Junk folder.', ur: 'اگر email نظر نہ آئے تو Spam یا Junk folder check کریں۔', ar: 'إذا لم تجد البريد، تحقق من مجلد الرسائل غير المرغوب فيها.', fa: 'اگر ایمیل را نمی‌بینید، پوشه Spam یا Junk را بررسی کنید.', de: 'Falls Sie die E-Mail nicht sehen, prüfen Sie Spam oder Junk.', zh: '如果没有看到邮件，请检查垃圾邮件文件夹。', fr: 'Si vous ne voyez pas l’e-mail, vérifiez le dossier spam.', es: 'Si no ves el correo, revisa Spam o correo no deseado.', tr: 'E-postayı görmüyorsanız Spam/Junk klasörünü kontrol edin.', hi: 'Email न दिखे तो Spam या Junk folder check करें।');

  String get emailVerifiedLogin => _v(en: 'Email verified successfully. Please login.', ur: 'Email کامیابی سے verify ہو گیا۔ براہ کرم login کریں۔', ar: 'تم توثيق البريد بنجاح. يرجى تسجيل الدخول.', fa: 'ایمیل با موفقیت تأیید شد. لطفاً وارد شوید.', de: 'E-Mail erfolgreich bestätigt. Bitte anmelden.', zh: '邮箱验证成功。请登录。', fr: 'E-mail vérifié avec succès. Veuillez vous connecter.', es: 'Correo verificado correctamente. Inicia sesión.', tr: 'E-posta başarıyla doğrulandı. Lütfen giriş yapın.', hi: 'Email successfully verify हो गया। कृपया login करें।');

  String get verificationEmailSentAgain => _v(en: 'Verification email sent again.', ur: 'Verification email دوبارہ بھیج دی گئی۔', ar: 'تم إرسال بريد التحقق مرة أخرى.', fa: 'ایمیل تأیید دوباره ارسال شد.', de: 'Bestätigungs-E-Mail erneut gesendet.', zh: '验证邮件已重新发送。', fr: 'E-mail de vérification renvoyé.', es: 'Correo de verificación reenviado.', tr: 'Doğrulama e-postası tekrar gönderildi.', hi: 'Verification email दोबारा भेज दी گئی۔');

  String get enterFullName => _v(en: 'Please enter your full name.', ur: 'براہ کرم اپنا مکمل نام درج کریں۔', ar: 'يرجى إدخال اسمك الكامل.', fa: 'لطفاً نام کامل خود را وارد کنید.', de: 'Bitte geben Sie Ihren vollständigen Namen ein.', zh: '请输入你的全名。', fr: 'Veuillez saisir votre nom complet.', es: 'Introduce tu nombre completo.', tr: 'Lütfen tam adınızı girin.', hi: 'कृपया अपना पूरा नाम दर्ज करें।');

  String get nameTooShort => _v(en: 'Name is too short.', ur: 'Name بہت چھوٹا ہے۔', ar: 'الاسم قصير جداً.', fa: 'نام خیلی کوتاه است.', de: 'Der Name ist zu kurz.', zh: '姓名太短。', fr: 'Le nom est trop court.', es: 'El nombre es demasiado corto.', tr: 'Ad çok kısa.', hi: 'Name बहुत छोटा है।');

  String get nameTooLong => _v(en: 'Name cannot be more than 50 characters.', ur: 'Name 50 characters سے زیادہ نہیں ہو سکتا۔', ar: 'لا يمكن أن يزيد الاسم عن 50 حرفاً.', fa: 'نام نمی‌تواند بیش از ۵۰ کاراکتر باشد.', de: 'Der Name darf nicht länger als 50 Zeichen sein.', zh: '姓名不能超过 50 个字符。', fr: 'Le nom ne peut pas dépasser 50 caractères.', es: 'El nombre no puede tener más de 50 caracteres.', tr: 'Ad 50 karakterden uzun olamaz.', hi: 'Name 50 characters से ज्यादा नहीं हो सकता।');

  String get enterEmail => _v(en: 'Please enter your email.', ur: 'براہ کرم اپنا email درج کریں۔', ar: 'يرجى إدخال بريدك الإلكتروني.', fa: 'لطفاً ایمیل خود را وارد کنید.', de: 'Bitte geben Sie Ihre E-Mail ein.', zh: '请输入你的邮箱。', fr: 'Veuillez saisir votre e-mail.', es: 'Introduce tu correo electrónico.', tr: 'Lütfen e-postanızı girin.', hi: 'कृपया अपना email दर्ज करें।');

  String get validEmail => _v(en: 'Please enter a valid email address.', ur: 'براہ کرم valid email address درج کریں۔', ar: 'يرجى إدخال بريد إلكتروني صالح.', fa: 'لطفاً یک آدرس ایمیل معتبر وارد کنید.', de: 'Bitte geben Sie eine gültige E-Mail-Adresse ein.', zh: '请输入有效的邮箱地址。', fr: 'Veuillez saisir une adresse e-mail valide.', es: 'Introduce un correo electrónico válido.', tr: 'Lütfen geçerli bir e-posta adresi girin.', hi: 'कृपया valid email address दर्ज करें।');

  String get emailTooLong => _v(en: 'Email cannot be more than 100 characters.', ur: 'Email 100 characters سے زیادہ نہیں ہو سکتا۔', ar: 'لا يمكن أن يزيد البريد الإلكتروني عن 100 حرف.', fa: 'ایمیل نمی‌تواند بیش از ۱۰۰ کاراکتر باشد.', de: 'Die E-Mail darf nicht länger als 100 Zeichen sein.', zh: '邮箱不能超过 100 个字符。', fr: 'L’e-mail ne peut pas dépasser 100 caractères.', es: 'El correo no puede tener más de 100 caracteres.', tr: 'E-posta 100 karakterden uzun olamaz.', hi: 'Email 100 characters से ज्यादा नहीं हो सकता।');

  String get enterPassword => _v(en: 'Please enter a password.', ur: 'براہ کرم password درج کریں۔', ar: 'يرجى إدخال كلمة مرور.', fa: 'لطفاً رمز عبور وارد کنید.', de: 'Bitte geben Sie ein Passwort ein.', zh: '请输入密码。', fr: 'Veuillez saisir un mot de passe.', es: 'Introduce una contraseña.', tr: 'Lütfen şifre girin.', hi: 'कृपया password दर्ज करें।');

  String get passwordExactly8 => _v(en: 'Password must be exactly 8 characters.', ur: 'Password exactly 8 characters کا ہونا چاہیے۔', ar: 'يجب أن تكون كلمة المرور 8 أحرف بالضبط.', fa: 'رمز عبور باید دقیقاً ۸ کاراکتر باشد.', de: 'Das Passwort muss genau 8 Zeichen haben.', zh: '密码必须正好 8 个字符。', fr: 'Le mot de passe doit contenir exactement 8 caractères.', es: 'La contraseña debe tener exactamente 8 caracteres.', tr: 'Şifre tam olarak 8 karakter olmalıdır.', hi: 'Password exactly 8 characters का होना चाहिए।');

  String get passwordNoSpaces => _v(en: 'Password cannot contain spaces.', ur: 'Password میں spaces نہیں ہو سکتیں۔', ar: 'لا يمكن أن تحتوي كلمة المرور على مسافات.', fa: 'رمز عبور نمی‌تواند فاصله داشته باشد.', de: 'Das Passwort darf keine Leerzeichen enthalten.', zh: '密码不能包含空格。', fr: 'Le mot de passe ne peut pas contenir d’espaces.', es: 'La contraseña no puede contener espacios.', tr: 'Şifre boşluk içeremez.', hi: 'Password में spaces नहीं हो सकते।');

  String get addUppercase => _v(en: 'Add at least one uppercase letter.', ur: 'کم از کم ایک uppercase letter شامل کریں۔', ar: 'أضف حرفاً كبيراً واحداً على الأقل.', fa: 'حداقل یک حرف بزرگ اضافه کنید.', de: 'Fügen Sie mindestens einen Großbuchstaben hinzu.', zh: '至少添加一个大写字母。', fr: 'Ajoutez au moins une majuscule.', es: 'Añade al menos una mayúscula.', tr: 'En az bir büyük harf ekleyin.', hi: 'कम से कम एक uppercase letter add करें।');

  String get addLowercase => _v(en: 'Add at least one lowercase letter.', ur: 'کم از کم ایک lowercase letter شامل کریں۔', ar: 'أضف حرفاً صغيراً واحداً على الأقل.', fa: 'حداقل یک حرف کوچک اضافه کنید.', de: 'Fügen Sie mindestens einen Kleinbuchstaben hinzu.', zh: '至少添加一个小写字母。', fr: 'Ajoutez au moins une minuscule.', es: 'Añade al menos una minúscula.', tr: 'En az bir küçük harf ekleyin.', hi: 'कम से कम एक lowercase letter add करें।');

  String get addNumber => _v(en: 'Add at least one number.', ur: 'کم از کم ایک number شامل کریں۔', ar: 'أضف رقماً واحداً على الأقل.', fa: 'حداقل یک عدد اضافه کنید.', de: 'Fügen Sie mindestens eine Zahl hinzu.', zh: '至少添加一个数字。', fr: 'Ajoutez au moins un chiffre.', es: 'Añade al menos un número.', tr: 'En az bir sayı ekleyin.', hi: 'कम से कम एक number add करें।');

  String get addSpecialCharacter => _v(en: 'Add at least one special character.', ur: 'کم از کم ایک special character شامل کریں۔', ar: 'أضف رمزاً خاصاً واحداً على الأقل.', fa: 'حداقل یک نماد خاص اضافه کنید.', de: 'Fügen Sie mindestens ein Sonderzeichen hinzu.', zh: '至少添加一个特殊字符。', fr: 'Ajoutez au moins un caractère spécial.', es: 'Añade al menos un carácter especial.', tr: 'En az bir özel karakter ekleyin.', hi: 'कम से कम एक special character add करें।');

  String get confirmPasswordRequired => _v(en: 'Please confirm your password.', ur: 'براہ کرم password confirm کریں۔', ar: 'يرجى تأكيد كلمة المرور.', fa: 'لطفاً رمز عبور را تأیید کنید.', de: 'Bitte bestätigen Sie Ihr Passwort.', zh: '请确认密码。', fr: 'Veuillez confirmer votre mot de passe.', es: 'Confirma tu contraseña.', tr: 'Lütfen şifrenizi onaylayın.', hi: 'कृपया password confirm करें।');

  String get passwordsDoNotMatch => _v(en: 'Passwords do not match.', ur: 'Passwords match نہیں ہو رہے۔', ar: 'كلمتا المرور غير متطابقتين.', fa: 'رمزهای عبور مطابقت ندارند.', de: 'Passwörter stimmen nicht überein.', zh: '密码不匹配。', fr: 'Les mots de passe ne correspondent pas.', es: 'Las contraseñas no coinciden.', tr: 'Şifreler eşleşmiyor.', hi: 'Passwords match नहीं हो रहे।');

  String get showPassword => _v(en: 'Show password', ur: 'Password دکھائیں', ar: 'إظهار كلمة المرور', fa: 'نمایش رمز عبور', de: 'Passwort anzeigen', zh: '显示密码', fr: 'Afficher le mot de passe', es: 'Mostrar contraseña', tr: 'Şifreyi göster', hi: 'Password दिखाएं');

  String get hidePassword => _v(en: 'Hide password', ur: 'Password چھپائیں', ar: 'إخفاء كلمة المرور', fa: 'پنهان کردن رمز عبور', de: 'Passwort ausblenden', zh: '隐藏密码', fr: 'Masquer le mot de passe', es: 'Ocultar contraseña', tr: 'Şifreyi gizle', hi: 'Password छुपाएं');

  String get ruleExactly8 => _v(en: 'Exactly 8 characters', ur: 'Exactly 8 characters', ar: '8 أحرف بالضبط', fa: 'دقیقاً ۸ کاراکتر', de: 'Genau 8 Zeichen', zh: '正好 8 个字符', fr: 'Exactement 8 caractères', es: 'Exactamente 8 caracteres', tr: 'Tam 8 karakter', hi: 'Exactly 8 characters');

  String get ruleUppercase => _v(en: 'Uppercase letter', ur: 'Uppercase letter', ar: 'حرف كبير', fa: 'حرف بزرگ', de: 'Großbuchstabe', zh: '大写字母', fr: 'Majuscule', es: 'Mayúscula', tr: 'Büyük harf', hi: 'Uppercase letter');

  String get ruleLowercase => _v(en: 'Lowercase letter', ur: 'Lowercase letter', ar: 'حرف صغير', fa: 'حرف کوچک', de: 'Kleinbuchstabe', zh: '小写字母', fr: 'Minuscule', es: 'Minúscula', tr: 'Küçük harf', hi: 'Lowercase letter');

  String get ruleNumber => _v(en: 'Number', ur: 'Number', ar: 'رقم', fa: 'عدد', de: 'Zahl', zh: '数字', fr: 'Chiffre', es: 'Número', tr: 'Sayı', hi: 'Number');

  String get ruleSpecialCharacter => _v(en: 'Special character', ur: 'Special character', ar: 'رمز خاص', fa: 'نماد خاص', de: 'Sonderzeichen', zh: '特殊字符', fr: 'Caractère spécial', es: 'Carácter especial', tr: 'Özel karakter', hi: 'Special character');

  String get ruleNoSpaces => _v(en: 'No spaces', ur: 'No spaces', ar: 'بدون مسافات', fa: 'بدون فاصله', de: 'Keine Leerzeichen', zh: '无空格', fr: 'Pas d’espaces', es: 'Sin espacios', tr: 'Boşluk yok', hi: 'No spaces');
}