import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _obscurePassword = true;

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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(authRepositoryProvider).loginWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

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

  String? _validateEmail(String? value, _LoginTexts t) {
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

  String? _validatePassword(String? value, _LoginTexts t) {
    final password = value ?? '';

    if (password.isEmpty) {
      return t.enterPassword;
    }

    if (password.length > 64) {
      return t.passwordTooLong;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _LoginTexts(languageCode);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;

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
                        maxWidth: 1060,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 460,
                                      child: _BrandPanel(t: t),
                                    ),
                                    const SizedBox(width: 34),
                                    SizedBox(
                                      width: 480,
                                      child: _LoginFormCard(
                                        formKey: _formKey,
                                        emailController: _emailController,
                                        passwordController: _passwordController,
                                        isLoading: _isLoading,
                                        obscurePassword: _obscurePassword,
                                        onTogglePassword: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                        onLogin: _login,
                                        onGoogle: _continueWithGoogle,
                                        validateEmail: (value) =>
                                            _validateEmail(value, t),
                                        validatePassword: (value) =>
                                            _validatePassword(value, t),
                                        t: t,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _CompactLogo(t: t),
                                    const SizedBox(height: 24),
                                    _LoginFormCard(
                                      formKey: _formKey,
                                      emailController: _emailController,
                                      passwordController: _passwordController,
                                      isLoading: _isLoading,
                                      obscurePassword: _obscurePassword,
                                      onTogglePassword: () {
                                        setState(() {
                                          _obscurePassword =
                                              !_obscurePassword;
                                        });
                                      },
                                      onLogin: _login,
                                      onGoogle: _continueWithGoogle,
                                      validateEmail: (value) =>
                                          _validateEmail(value, t),
                                      validatePassword: (value) =>
                                          _validatePassword(value, t),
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

class _BrandPanel extends StatelessWidget {
  final _LoginTexts t;

  const _BrandPanel({
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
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
            color: colorScheme.primary.withOpacity(0.25),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withOpacity(0.28),
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'SmartSpend AI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            t.brandSubtitle,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.55,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 30),
          _BrandFeature(
            icon: Icons.insights_rounded,
            text: t.featureInsights,
          ),
          const SizedBox(height: 14),
          _BrandFeature(
            icon: Icons.savings_rounded,
            text: t.featureBudget,
          ),
          const SizedBox(height: 14),
          _BrandFeature(
            icon: Icons.security_rounded,
            text: t.featureSecure,
          ),
        ],
      ),
    );
  }
}

class _BrandFeature extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BrandFeature({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactLogo extends StatelessWidget {
  final _LoginTexts t;

  const _CompactLogo({
    required this.t,
  });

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
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 36,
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

class _LoginFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final VoidCallback onGoogle;
  final String? Function(String?) validateEmail;
  final String? Function(String?) validatePassword;
  final _LoginTexts t;

  const _LoginFormCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onLogin,
    required this.onGoogle,
    required this.validateEmail,
    required this.validatePassword,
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
              t.welcomeBack,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.loginSubtitle,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 28),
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
              textInputAction: TextInputAction.done,
              maxLength: 64,
              onFieldSubmitted: (_) => onLogin(),
              decoration: InputDecoration(
                labelText: t.password,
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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isLoading
                    ? null
                    : () => context.push(AppRoutes.forgotPassword),
                child: Text(t.forgotPassword),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: isLoading ? null : onLogin,
                child: isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Text(t.login),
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
                    t.newToSmartSpend,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => context.go(AppRoutes.signup),
                    child: Text(t.createAccount),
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

class _LoginTexts {
  final String code;

  const _LoginTexts(this.code);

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

  String get welcomeBack => _v(
        en: 'Welcome Back',
        ur: 'خوش آمدید',
        ar: 'مرحباً بعودتك',
        fa: 'خوش آمدید',
        de: 'Willkommen zurück',
        zh: '欢迎回来',
        fr: 'Bon retour',
        es: 'Bienvenido de nuevo',
        tr: 'Tekrar Hoş Geldiniz',
        hi: 'वापसी पर स्वागत है',
      );

  String get loginSubtitle => _v(
        en: 'Login to continue managing your money.',
        ur: 'اپنی رقم manage کرنے کے لیے login کریں۔',
        ar: 'سجّل الدخول لمتابعة إدارة أموالك.',
        fa: 'برای ادامه مدیریت پول خود وارد شوید.',
        de: 'Melden Sie sich an, um Ihr Geld weiter zu verwalten.',
        zh: '登录以继续管理你的资金。',
        fr: 'Connectez-vous pour continuer à gérer votre argent.',
        es: 'Inicia sesión para seguir gestionando tu dinero.',
        tr: 'Paranızı yönetmeye devam etmek için giriş yapın.',
        hi: 'अपना पैसा manage करने के लिए login करें।',
      );

  String get email => _v(
        en: 'Email',
        ur: 'ای میل',
        ar: 'البريد الإلكتروني',
        fa: 'ایمیل',
        de: 'E-Mail',
        zh: '邮箱',
        fr: 'E-mail',
        es: 'Correo electrónico',
        tr: 'E-posta',
        hi: 'ईमेल',
      );

  String get password => _v(
        en: 'Password',
        ur: 'پاس ورڈ',
        ar: 'كلمة المرور',
        fa: 'رمز عبور',
        de: 'Passwort',
        zh: '密码',
        fr: 'Mot de passe',
        es: 'Contraseña',
        tr: 'Şifre',
        hi: 'पासवर्ड',
      );

  String get forgotPassword => _v(
        en: 'Forgot Password?',
        ur: 'پاس ورڈ بھول گئے؟',
        ar: 'هل نسيت كلمة المرور؟',
        fa: 'رمز عبور را فراموش کرده‌اید؟',
        de: 'Passwort vergessen?',
        zh: '忘记密码？',
        fr: 'Mot de passe oublié ?',
        es: '¿Olvidaste tu contraseña?',
        tr: 'Şifrenizi mi unuttunuz?',
        hi: 'पासवर्ड भूल गए?',
      );

  String get login => _v(
        en: 'Login',
        ur: 'لاگ اِن',
        ar: 'تسجيل الدخول',
        fa: 'ورود',
        de: 'Anmelden',
        zh: '登录',
        fr: 'Connexion',
        es: 'Iniciar sesión',
        tr: 'Giriş Yap',
        hi: 'लॉग इन',
      );

  String get continueWithGoogle => _v(
        en: 'Continue with Google',
        ur: 'Google کے ساتھ continue کریں',
        ar: 'المتابعة باستخدام Google',
        fa: 'ادامه با Google',
        de: 'Mit Google fortfahren',
        zh: '使用 Google 继续',
        fr: 'Continuer avec Google',
        es: 'Continuar con Google',
        tr: 'Google ile Devam Et',
        hi: 'Google के साथ जारी रखें',
      );

  String get newToSmartSpend => _v(
        en: 'New to SmartSpend?',
        ur: 'SmartSpend پر نئے ہیں؟',
        ar: 'جديد على SmartSpend؟',
        fa: 'در SmartSpend جدید هستید؟',
        de: 'Neu bei SmartSpend?',
        zh: '新使用 SmartSpend？',
        fr: 'Nouveau sur SmartSpend ?',
        es: '¿Nuevo en SmartSpend?',
        tr: 'SmartSpend’de yeni misiniz?',
        hi: 'SmartSpend पर नए हैं?',
      );

  String get createAccount => _v(
        en: 'Create Account',
        ur: 'اکاؤنٹ بنائیں',
        ar: 'إنشاء حساب',
        fa: 'ایجاد حساب',
        de: 'Konto erstellen',
        zh: '创建账户',
        fr: 'Créer un compte',
        es: 'Crear cuenta',
        tr: 'Hesap Oluştur',
        hi: 'अकाउंट बनाएं',
      );

  String get enterEmail => _v(
        en: 'Please enter your email.',
        ur: 'براہ کرم اپنا email درج کریں۔',
        ar: 'يرجى إدخال بريدك الإلكتروني.',
        fa: 'لطفاً ایمیل خود را وارد کنید.',
        de: 'Bitte geben Sie Ihre E-Mail ein.',
        zh: '请输入你的邮箱。',
        fr: 'Veuillez saisir votre e-mail.',
        es: 'Introduce tu correo electrónico.',
        tr: 'Lütfen e-postanızı girin.',
        hi: 'कृपया अपना email दर्ज करें।',
      );

  String get validEmail => _v(
        en: 'Please enter a valid email address.',
        ur: 'براہ کرم درست email address درج کریں۔',
        ar: 'يرجى إدخال بريد إلكتروني صالح.',
        fa: 'لطفاً یک آدرس ایمیل معتبر وارد کنید.',
        de: 'Bitte geben Sie eine gültige E-Mail-Adresse ein.',
        zh: '请输入有效的邮箱地址。',
        fr: 'Veuillez saisir une adresse e-mail valide.',
        es: 'Introduce un correo electrónico válido.',
        tr: 'Lütfen geçerli bir e-posta adresi girin.',
        hi: 'कृपया valid email address दर्ज करें।',
      );

  String get emailTooLong => _v(
        en: 'Email cannot be more than 100 characters.',
        ur: 'Email 100 characters سے زیادہ نہیں ہو سکتا۔',
        ar: 'لا يمكن أن يزيد البريد الإلكتروني عن 100 حرف.',
        fa: 'ایمیل نمی‌تواند بیش از ۱۰۰ کاراکتر باشد.',
        de: 'Die E-Mail darf nicht länger als 100 Zeichen sein.',
        zh: '邮箱不能超过 100 个字符。',
        fr: 'L’e-mail ne peut pas dépasser 100 caractères.',
        es: 'El correo no puede tener más de 100 caracteres.',
        tr: 'E-posta 100 karakterden uzun olamaz.',
        hi: 'Email 100 characters से ज्यादा नहीं हो सकता।',
      );

  String get enterPassword => _v(
        en: 'Please enter your password.',
        ur: 'براہ کرم اپنا password درج کریں۔',
        ar: 'يرجى إدخال كلمة المرور.',
        fa: 'لطفاً رمز عبور خود را وارد کنید.',
        de: 'Bitte geben Sie Ihr Passwort ein.',
        zh: '请输入你的密码。',
        fr: 'Veuillez saisir votre mot de passe.',
        es: 'Introduce tu contraseña.',
        tr: 'Lütfen şifrenizi girin.',
        hi: 'कृपया अपना password दर्ज करें।',
      );

  String get passwordTooLong => _v(
        en: 'Password cannot be more than 64 characters.',
        ur: 'Password 64 characters سے زیادہ نہیں ہو سکتا۔',
        ar: 'لا يمكن أن تزيد كلمة المرور عن 64 حرفاً.',
        fa: 'رمز عبور نمی‌تواند بیش از ۶۴ کاراکتر باشد.',
        de: 'Das Passwort darf nicht länger als 64 Zeichen sein.',
        zh: '密码不能超过 64 个字符。',
        fr: 'Le mot de passe ne peut pas dépasser 64 caractères.',
        es: 'La contraseña no puede tener más de 64 caracteres.',
        tr: 'Şifre 64 karakterden uzun olamaz.',
        hi: 'Password 64 characters से ज्यादा नहीं हो सकता।',
      );

  String get showPassword => _v(
        en: 'Show password',
        ur: 'Password دکھائیں',
        ar: 'إظهار كلمة المرور',
        fa: 'نمایش رمز عبور',
        de: 'Passwort anzeigen',
        zh: '显示密码',
        fr: 'Afficher le mot de passe',
        es: 'Mostrar contraseña',
        tr: 'Şifreyi göster',
        hi: 'Password दिखाएं',
      );

  String get hidePassword => _v(
        en: 'Hide password',
        ur: 'Password چھپائیں',
        ar: 'إخفاء كلمة المرور',
        fa: 'پنهان کردن رمز عبور',
        de: 'Passwort ausblenden',
        zh: '隐藏密码',
        fr: 'Masquer le mot de passe',
        es: 'Ocultar contraseña',
        tr: 'Şifreyi gizle',
        hi: 'Password छुपाएं',
      );

  String get brandSubtitle => _v(
        en:
            'Track expenses, understand spending habits, and make better money decisions with a clean AI-powered dashboard.',
        ur:
            'Expenses track کریں، spending habits سمجھیں، اور AI dashboard کے ساتھ بہتر money decisions لیں۔',
        ar:
            'تتبع المصروفات وافهم عادات الإنفاق واتخذ قرارات مالية أفضل من لوحة ذكية.',
        fa:
            'هزینه‌ها را پیگیری کنید، عادت‌های خرج را بشناسید و تصمیم‌های مالی بهتر بگیرید.',
        de:
            'Verfolgen Sie Ausgaben, verstehen Sie Gewohnheiten und treffen Sie bessere Finanzentscheidungen.',
        zh: '跟踪支出、了解消费习惯，并通过智能仪表板做出更好的财务决策。',
        fr:
            'Suivez vos dépenses, comprenez vos habitudes et prenez de meilleures décisions financières.',
        es:
            'Controla gastos, entiende tus hábitos y toma mejores decisiones financieras.',
        tr:
            'Giderleri takip edin, harcama alışkanlıklarını anlayın ve daha iyi kararlar alın.',
        hi:
            'Expenses track करें, spending habits समझें और AI dashboard से बेहतर money decisions लें।',
      );

  String get featureInsights => _v(
        en: 'AI insights for smarter monthly spending',
        ur: 'بہتر monthly spending کے لیے AI insights',
        ar: 'رؤى ذكية لإنفاق شهري أفضل',
        fa: 'بینش AI برای خرج ماهانه هوشمندتر',
        de: 'KI-Einblicke für klügere Monatsausgaben',
        zh: 'AI 洞察帮助更聪明地月度消费',
        fr: 'Aperçus IA pour mieux dépenser',
        es: 'Ideas IA para gastos mensuales inteligentes',
        tr: 'Daha akıllı aylık harcama için AI içgörüleri',
        hi: 'बेहतर monthly spending के लिए AI insights',
      );

  String get featureBudget => _v(
        en: 'Budgets, savings goals, and reports',
        ur: 'Budgets، savings goals اور reports',
        ar: 'ميزانيات وأهداف ادخار وتقارير',
        fa: 'بودجه، اهداف پس‌انداز و گزارش‌ها',
        de: 'Budgets, Sparziele und Berichte',
        zh: '预算、储蓄目标和报告',
        fr: 'Budgets, objectifs et rapports',
        es: 'Presupuestos, metas e informes',
        tr: 'Bütçeler, tasarruf hedefleri ve raporlar',
        hi: 'Budgets, savings goals और reports',
      );

  String get featureSecure => _v(
        en: 'Secure account access with Firebase',
        ur: 'Firebase کے ساتھ secure account access',
        ar: 'وصول آمن للحساب عبر Firebase',
        fa: 'دسترسی امن حساب با Firebase',
        de: 'Sicherer Kontozugriff mit Firebase',
        zh: '通过 Firebase 安全访问账户',
        fr: 'Accès sécurisé avec Firebase',
        es: 'Acceso seguro con Firebase',
        tr: 'Firebase ile güvenli hesap erişimi',
        hi: 'Firebase के साथ secure account access',
      );
}