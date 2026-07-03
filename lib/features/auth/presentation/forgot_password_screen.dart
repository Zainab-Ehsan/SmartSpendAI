import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/localization/app_language_provider.dart';
import '../providers/auth_providers.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isSending = false;
  bool _isGoogleLoading = false;
  bool _emailSent = false;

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
    super.dispose();
  }

  Future<void> _sendResetEmail(_ForgotPasswordTexts t) async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSending = true;
      _emailSent = false;
    });

    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(
            email: _emailController.text.trim(),
          );

      if (!mounted) return;

      setState(() {
        _emailSent = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.passwordResetEmailSent),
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
        _isSending = false;
      });
    }
  }

  Future<void> _continueWithGoogle() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isGoogleLoading = true;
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
        _isGoogleLoading = false;
      });
    }
  }

  String? _validateEmail(String? value, _ForgotPasswordTexts t) {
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

  @override
  Widget build(BuildContext context) {
    final languageCode = ref.watch(appLocaleProvider).languageCode;
    final t = _ForgotPasswordTexts(languageCode);

    final isBusy = _isSending || _isGoogleLoading;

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
                              _ForgotPasswordLogo(t: t),
                              const SizedBox(height: 24),
                              _ForgotPasswordFormCard(
                                formKey: _formKey,
                                emailController: _emailController,
                                isBusy: isBusy,
                                isSending: _isSending,
                                isGoogleLoading: _isGoogleLoading,
                                emailSent: _emailSent,
                                onSendResetEmail: () => _sendResetEmail(t),
                                onGoogle: _continueWithGoogle,
                                validateEmail: (value) =>
                                    _validateEmail(value, t),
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

class _ForgotPasswordLogo extends StatelessWidget {
  final _ForgotPasswordTexts t;

  const _ForgotPasswordLogo({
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
            Icons.lock_reset_rounded,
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

class _ForgotPasswordFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final bool isBusy;
  final bool isSending;
  final bool isGoogleLoading;
  final bool emailSent;
  final VoidCallback onSendResetEmail;
  final VoidCallback onGoogle;
  final String? Function(String?) validateEmail;
  final _ForgotPasswordTexts t;

  const _ForgotPasswordFormCard({
    required this.formKey,
    required this.emailController,
    required this.isBusy,
    required this.isSending,
    required this.isGoogleLoading,
    required this.emailSent,
    required this.onSendResetEmail,
    required this.onGoogle,
    required this.validateEmail,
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
              t.resetYourPassword,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.7,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              t.resetSubtitle,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 28),

            TextFormField(
              controller: emailController,
              enabled: !isBusy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              maxLength: 100,
              onFieldSubmitted: (_) => onSendResetEmail(),
              decoration: InputDecoration(
                labelText: t.email,
                hintText: t.emailHint,
                prefixIcon: const Icon(Icons.email_outlined),
                counterText: '',
              ),
              validator: validateEmail,
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: isBusy ? null : onSendResetEmail,
                icon: isSending
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.email_outlined),
                label: Text(
                  isSending ? t.sending : t.sendResetEmail,
                ),
              ),
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onGoogle,
                icon: isGoogleLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.g_mobiledata_rounded,
                        size: 30,
                      ),
                label: Text(
                  isGoogleLoading ? t.connecting : t.continueWithGoogle,
                ),
              ),
            ),

            if (emailSent) ...[
              const SizedBox(height: 20),
              _ResetEmailSuccessCard(
                message: t.resetLinkSentMessage,
              ),
            ],

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.googleSignInMessage,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                children: [
                  Text(
                    t.rememberPassword,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed:
                        isBusy ? null : () => context.go(AppRoutes.login),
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

class _ResetEmailSuccessCard extends StatelessWidget {
  final String message;

  const _ResetEmailSuccessCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16A34A).withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF16A34A).withOpacity(0.16),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF16A34A),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                height: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgotPasswordTexts {
  final String code;

  const _ForgotPasswordTexts(this.code);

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

  String get forgotPassword => _v(
        en: 'Forgot Password',
        ur: 'پاس ورڈ بھول گئے',
        ar: 'نسيت كلمة المرور',
        fa: 'فراموشی رمز عبور',
        de: 'Passwort vergessen',
        zh: '忘记密码',
        fr: 'Mot de passe oublié',
        es: 'Olvidé mi contraseña',
        tr: 'Şifremi Unuttum',
        hi: 'पासवर्ड भूल गए',
      );

  String get resetYourPassword => _v(
        en: 'Reset your password',
        ur: 'اپنا پاس ورڈ reset کریں',
        ar: 'إعادة تعيين كلمة المرور',
        fa: 'بازنشانی رمز عبور',
        de: 'Passwort zurücksetzen',
        zh: '重置密码',
        fr: 'Réinitialiser votre mot de passe',
        es: 'Restablece tu contraseña',
        tr: 'Şifrenizi sıfırlayın',
        hi: 'अपना पासवर्ड reset करें',
      );

  String get resetSubtitle => _v(
        en:
            'Enter your account email. We will send a secure reset link so you can create a new password.',
        ur:
            'اپنے account کا email درج کریں۔ ہم secure reset link بھیجیں گے تاکہ آپ نیا password بنا سکیں۔',
        ar:
            'أدخل بريد حسابك الإلكتروني. سنرسل رابط إعادة تعيين آمن لتتمكن من إنشاء كلمة مرور جديدة.',
        fa:
            'ایمیل حساب خود را وارد کنید. لینک امن بازنشانی ارسال می‌شود تا رمز جدید بسازید.',
        de:
            'Geben Sie die E-Mail Ihres Kontos ein. Wir senden einen sicheren Link zum Zurücksetzen.',
        zh: '输入你的账户邮箱。我们会发送安全重置链接，便于你创建新密码。',
        fr:
            'Saisissez l’e-mail de votre compte. Nous enverrons un lien sécurisé pour créer un nouveau mot de passe.',
        es:
            'Introduce el correo de tu cuenta. Enviaremos un enlace seguro para crear una nueva contraseña.',
        tr:
            'Hesap e-postanızı girin. Yeni şifre oluşturmanız için güvenli bir sıfırlama bağlantısı göndereceğiz.',
        hi:
            'अपने account का email दर्ज करें। हम secure reset link भेजेंगे ताकि आप नया password बना सकें।',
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

  String get emailHint => _v(
        en: 'Enter your registered email',
        ur: 'اپنا registered email درج کریں',
        ar: 'أدخل بريدك الإلكتروني المسجل',
        fa: 'ایمیل ثبت‌شده خود را وارد کنید',
        de: 'Geben Sie Ihre registrierte E-Mail ein',
        zh: '输入你的注册邮箱',
        fr: 'Entrez votre e-mail enregistré',
        es: 'Introduce tu correo registrado',
        tr: 'Kayıtlı e-postanızı girin',
        hi: 'अपना registered email दर्ज करें',
      );

  String get sendResetEmail => _v(
        en: 'Send Reset Email',
        ur: 'Reset Email بھیجیں',
        ar: 'إرسال بريد إعادة التعيين',
        fa: 'ارسال ایمیل بازنشانی',
        de: 'Reset-E-Mail senden',
        zh: '发送重置邮件',
        fr: 'Envoyer l’e-mail',
        es: 'Enviar correo de restablecimiento',
        tr: 'Sıfırlama E-postası Gönder',
        hi: 'Reset Email भेजें',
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

  String get connecting => _v(
        en: 'Connecting...',
        ur: 'Connect ہو رہا ہے...',
        ar: 'جارٍ الاتصال...',
        fa: 'در حال اتصال...',
        de: 'Verbinden...',
        zh: '正在连接...',
        fr: 'Connexion...',
        es: 'Conectando...',
        tr: 'Bağlanıyor...',
        hi: 'Connect हो रहा है...',
      );

  String get resetLinkSentMessage => _v(
        en:
            'Reset link sent. Open your email, tap the link, create a new password, then return to login.',
        ur:
            'Reset link بھیج دیا گیا۔ اپنا email کھولیں، link پر tap کریں، نیا password بنائیں، پھر login پر واپس آئیں۔',
        ar:
            'تم إرسال رابط إعادة التعيين. افتح بريدك، اضغط الرابط، أنشئ كلمة مرور جديدة، ثم عد لتسجيل الدخول.',
        fa:
            'لینک بازنشانی ارسال شد. ایمیل را باز کنید، روی لینک بزنید، رمز جدید بسازید، سپس وارد شوید.',
        de:
            'Reset-Link gesendet. Öffnen Sie Ihre E-Mail, tippen Sie auf den Link, erstellen Sie ein neues Passwort und melden Sie sich an.',
        zh: '重置链接已发送。打开邮箱，点击链接，创建新密码，然后返回登录。',
        fr:
            'Lien envoyé. Ouvrez votre e-mail, appuyez sur le lien, créez un nouveau mot de passe, puis reconnectez-vous.',
        es:
            'Enlace enviado. Abre tu correo, toca el enlace, crea una nueva contraseña y vuelve a iniciar sesión.',
        tr:
            'Sıfırlama bağlantısı gönderildi. E-postayı açın, bağlantıya dokunun, yeni şifre oluşturun ve girişe dönün.',
        hi:
            'Reset link भेज दिया गया। Email खोलें, link tap करें, नया password बनाएं, फिर login पर वापस आएं।',
      );

  String get googleSignInMessage => _v(
        en:
            'Using Google sign-in? You do not need to reset a password. Tap Continue with Google instead.',
        ur:
            'Google sign-in استعمال کر رہے ہیں؟ آپ کو password reset کرنے کی ضرورت نہیں۔ Continue with Google پر tap کریں۔',
        ar:
            'هل تستخدم تسجيل الدخول عبر Google؟ لا تحتاج إلى إعادة تعيين كلمة مرور. اضغط المتابعة باستخدام Google.',
        fa:
            'از ورود با Google استفاده می‌کنید؟ نیازی به بازنشانی رمز ندارید. روی ادامه با Google بزنید.',
        de:
            'Nutzen Sie Google-Anmeldung? Sie müssen kein Passwort zurücksetzen. Tippen Sie stattdessen auf Mit Google fortfahren.',
        zh: '使用 Google 登录？无需重置密码。请点击使用 Google 继续。',
        fr:
            'Vous utilisez Google ? Pas besoin de réinitialiser un mot de passe. Appuyez sur Continuer avec Google.',
        es:
            '¿Usas inicio con Google? No necesitas restablecer contraseña. Toca Continuar con Google.',
        tr:
            'Google ile giriş mi kullanıyorsunuz? Şifre sıfırlamanız gerekmez. Google ile Devam Et’e dokunun.',
        hi:
            'Google sign-in इस्तेमाल कर रहे हैं? Password reset की जरूरत नहीं। Continue with Google tap करें।',
      );

  String get rememberPassword => _v(
        en: 'Remember password?',
        ur: 'Password یاد ہے؟',
        ar: 'هل تذكرت كلمة المرور؟',
        fa: 'رمز عبور را به یاد دارید؟',
        de: 'Passwort erinnert?',
        zh: '记得密码？',
        fr: 'Mot de passe retrouvé ?',
        es: '¿Recuerdas la contraseña?',
        tr: 'Şifrenizi hatırladınız mı?',
        hi: 'Password याद है?',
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

  String get passwordResetEmailSent => _v(
        en: 'Password reset email sent. Please check your inbox.',
        ur: 'Password reset email بھیج دی گئی۔ براہ کرم inbox check کریں۔',
        ar: 'تم إرسال بريد إعادة تعيين كلمة المرور. يرجى فحص صندوق الوارد.',
        fa: 'ایمیل بازنشانی رمز ارسال شد. صندوق ورودی را بررسی کنید.',
        de: 'Passwort-Reset-E-Mail gesendet. Prüfen Sie Ihren Posteingang.',
        zh: '密码重置邮件已发送。请检查收件箱。',
        fr: 'E-mail de réinitialisation envoyé. Vérifiez votre boîte.',
        es: 'Correo de restablecimiento enviado. Revisa tu bandeja.',
        tr:
            'Şifre sıfırlama e-postası gönderildi. Gelen kutunuzu kontrol edin.',
        hi: 'Password reset email भेज दी गई। कृपया inbox check करें।',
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
        ur: 'براہ کرم valid email address درج کریں۔',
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
}