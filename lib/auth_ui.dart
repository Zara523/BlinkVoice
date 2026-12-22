
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';

const Color _teal = Color(0xFF087F73);
const Color _tealDark = Color(0xFF075F57);
const Color _mint = Color(0xFFE5F4EF);
const Color _border = Color(0xFFDCEAE5);
const Color _muted = Color(0xFF71827E);
const double _radius = 16;
const double _buttonHeight = 56;

// ==================================================
// THEME COLORS
// ==================================================

Color _pageBg(BuildContext context) =>
    Theme.of(context).scaffoldBackgroundColor;

Color _surface(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

Color _textColor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Color _mutedColor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant;

Color _borderColor(BuildContext context) =>
    Theme.of(context).colorScheme.outlineVariant;

Color _softSurface(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerHighest;

// ==================================================
// SHARED HELPERS
// ==================================================

void showAppSnack(
    BuildContext context,
    String message, {
      bool error = false,
    }) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFD94B55) : _tealDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _buttonHeight,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _teal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _teal.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: loading
            ? const SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        )
            : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 21),
              const SizedBox(width: 10),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;

  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _buttonHeight,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _textColor(context),
          backgroundColor: _surface(context),
          side: BorderSide(color: _borderColor(context)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 12),
            ],
            if (icon != null) ...[
              Icon(icon, size: 21),
              const SizedBox(width: 10),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

class GoogleGlyph extends StatelessWidget {
  const GoogleGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: 26,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontWeight: FontWeight.w900,
          fontSize: 17,
        ),
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  final String text;

  const OrDivider({super.key, this.text = 'OR'});

  @override
  Widget build(BuildContext context) {
    final muted = _mutedColor(context);
    final border = _borderColor(context);

    return Row(
      children: [
        Expanded(child: Divider(color: border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            text,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(child: Divider(color: border)),
      ],
    );
  }
}

// ==================================================
// APP TEXT FIELD - UPDATED LEFT ALIGNMENT
// ==================================================

class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final text = _textColor(context);
    final muted = _mutedColor(context);
    final border = _borderColor(context);

    return TextFormField(
      controller: widget.controller,
      textAlign: TextAlign.start,
      textDirection: TextDirection.ltr,
      obscureText: widget.isPassword && _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      style: TextStyle(color: text, fontSize: 16),
      cursorColor: _teal,
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(color: muted),
        prefixIcon: Icon(widget.icon, color: _teal, size: 21),
        suffixIcon: widget.isPassword
            ? IconButton(
          tooltip: _hidden ? 'Show password' : 'Hide password',
          icon: Icon(
            _hidden
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: muted,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        )
            : null,
        filled: true,
        fillColor: _surface(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 19,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: _teal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
    );
  }
}

// ==================================================
// LOGO
// ==================================================

class BlinkLogoMark extends StatelessWidget {
  final double size;
  final double blink;
  final bool withTile;

  const BlinkLogoMark({
    super.key,
    this.size = 96,
    this.blink = 0,
    this.withTile = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.asset(
          'assets/images/logo.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
            color: _softSurface(context),
            alignment: Alignment.center,
            child: const Text(
              'BV',
              style: TextStyle(
                color: _teal,
                fontWeight: FontWeight.w900,
                fontSize: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BlinkLogo extends StatelessWidget {
  final double markSize;
  final bool vertical;

  const BlinkLogo({
    super.key,
    this.markSize = 72,
    this.vertical = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BlinkLogoMark(size: markSize),
        const SizedBox(height: 12),
        Text(
          'BlinkVoice',
          style: TextStyle(
            color: _textColor(context),
            fontWeight: FontWeight.w800,
            fontSize: 25,
          ),
        ),
      ],
    );
  }
}

// ==================================================
// SPLASH SCREEN
// ==================================================

class SplashScreen extends StatefulWidget {
  final Widget next;

  const SplashScreen({
    super.key,
    required this.next,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();

    _controller.forward().whenComplete(() {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => widget.next),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _textColor(context);
    final muted = _mutedColor(context);

    return Scaffold(
      backgroundColor: _pageBg(context),
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Opacity(
              opacity: _controller.value.clamp(0.0, 1.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'BlinkVoice',
                    style: TextStyle(
                      color: text,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Communication made simple.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 42),
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _teal,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==================================================
// ONBOARDING
// ==================================================

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  final IconData icon;
  final String title;
  final String body;

  const _Slide(this.icon, this.title, this.body);
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _page = PageController();
  int _index = 0;

  static const List<_Slide> _slides = [
    _Slide(
      Icons.visibility_outlined,
      'Communicate through your eyes',
      'Use your blinks to select letters, create messages and speak.',
    ),
    _Slide(
      Icons.remove_red_eye_outlined,
      'Blink detection',
      'BlinkVoice uses your front camera to detect eye movements on your phone.',
    ),
    _Slide(
      Icons.record_voice_over_outlined,
      'Turn words into speech',
      'Use speech, quick phrases and emergency communication.',
    ),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() {
    AuthService.instance.markOnboardingSeen();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    final text = _textColor(context);
    final muted = _mutedColor(context);
    final border = _borderColor(context);

    return Scaffold(
      backgroundColor: _pageBg(context),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: last ? null : _finish,
                child: Text(
                  'Skip',
                  style: TextStyle(color: muted),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final slide = _slides[i];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 155,
                          width: 155,
                          decoration: BoxDecoration(
                            color: _softSurface(context),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide.icon,
                            color: _teal,
                            size: 76,
                          ),
                        ),
                        const SizedBox(height: 38),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: text,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.body,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: muted,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                    (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: i == _index ? 25 : 8,
                  decoration: BoxDecoration(
                    color: i == _index ? _teal : border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryButton(
                label: last ? 'Get started' : 'Next',
                onPressed: () {
                  if (last) {
                    _finish();
                  } else {
                    _page.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// AUTH HEADER
// ==================================================

class AuthDecorativeHeader extends StatelessWidget {
  final VoidCallback? onBack;

  const AuthDecorativeHeader({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 155,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF123F35),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(65),
            bottomRight: Radius.circular(20),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 10,
              left: 24,
              child: Icon(
                Icons.eco_rounded,
                size: 75,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            Positioned(
              right: 24,
              top: 12,
              child: Icon(
                Icons.spa_rounded,
                size: 72,
                color: const Color(0xFF78B69A).withValues(alpha: 0.45),
              ),
            ),
            Positioned(
              left: 105,
              bottom: 5,
              child: Icon(
                Icons.eco_rounded,
                size: 48,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              right: 105,
              bottom: 8,
              child: Icon(
                Icons.eco_rounded,
                size: 44,
                color: const Color(0xFF78B69A).withValues(alpha: 0.28),
              ),
            ),
            if (onBack != null)
              Positioned(
                top: 10,
                left: 10,
                child: IconButton(
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            Center(
              child: Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.graphic_eq_rounded,
                      color: _teal,
                      size: 42,
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              bottom: 12,
              child: Icon(
                Icons.graphic_eq_rounded,
                color: Color(0xFFB9E8D5),
                size: 23,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// AUTH GATE
// ==================================================

class AuthGate extends StatelessWidget {
  final Widget home;

  const AuthGate({
    super.key,
    required this.home,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.instance.isGuest,
      builder: (context, guest, _) {
        if (guest) return home;

        return StreamBuilder<User?>(
          stream: AuthService.instance.authChanges,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: _pageBg(context),
                body: const Center(
                  child: CircularProgressIndicator(color: _teal),
                ),
              );
            }

            if (snapshot.data != null) return home;

            return ValueListenableBuilder<bool>(
              valueListenable: AuthService.instance.onboardingSeen,
              builder: (context, seen, _) {
                return seen
                    ? const LoginScreen()
                    : const OnboardingScreen();
              },
            );
          },
        );
      },
    );
  }
}

// ==================================================
// LOGIN SCREEN
// ==================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService.instance;

  StreamSubscription? _net;

  bool _loading = false;
  bool _googleLoading = false;
  bool _online = true;

  @override
  void initState() {
    super.initState();

    _auth.hasInternet().then((value) {
      if (mounted) setState(() => _online = value);
    });

    _net = Connectivity().onConnectivityChanged.listen((results) {
      if (mounted) {
        setState(() {
          _online = !results.contains(ConnectivityResult.none);
        });
      }
    });
  }

  @override
  void dispose() {
    _net?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;

    if (!_online) {
      showAppSnack(
        context,
        'Internet required for account login. Use Guest mode offline.',
        error: true,
      );
      return;
    }

    setState(() => _loading = true);

    try {
      await _auth.signInWithEmail(_email.text.trim(), _password.text);
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (!_online) {
      showAppSnack(context, 'Google sign-in needs internet.', error: true);
      return;
    }

    setState(() => _googleLoading = true);

    try {
      final signedIn = await _auth.signInWithGoogle();

      if (mounted && !signedIn) {
        showAppSnack(context, 'Google sign-in was cancelled.');
      }
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _guest() async {
    try {
      await _auth.continueAsGuest();
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not start Guest mode.', error: true);
      }
    }
  }

  void _forgot() {
    final controller = TextEditingController(text: _email.text);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: _borderColor(context)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            28,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reset password',
                style: TextStyle(
                  color: _textColor(ctx),
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Enter your email address.',
                style: TextStyle(color: _mutedColor(ctx)),
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: controller,
                label: 'Email',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Send reset link',
                onPressed: () async {
                  if (controller.text.trim().isEmpty) {
                    showAppSnack(
                      ctx,
                      'Enter your email address.',
                      error: true,
                    );
                    return;
                  }

                  try {
                    await _auth.sendPasswordReset(controller.text.trim());

                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();

                    if (mounted) {
                      showAppSnack(
                        context,
                        'Reset link sent. Check your inbox.',
                      );
                    }
                  } on AuthException catch (e) {
                    if (ctx.mounted) {
                      showAppSnack(ctx, e.message, error: true);
                    }
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _openSignup() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SignupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = _textColor(context);
    final muted = _mutedColor(context);

    return Scaffold(
      backgroundColor: _pageBg(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 35, 24, 28),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Text(
                  'BlinkVoice',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: text,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 35),
                Text(
                  'Welcome back',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: text,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Login to your account',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 14),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  controller: _email,
                  label: 'Enter Email',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  icon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter your password';
                    }
                    return null;
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _forgot,
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        color: _teal,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Login',
                  onPressed: _login,
                  loading: _loading,
                ),
                const SizedBox(height: 22),
                const OrDivider(text: 'OR'),
                const SizedBox(height: 18),
                _googleLoading
                    ? const SizedBox(
                  height: _buttonHeight,
                  child: Center(
                    child: CircularProgressIndicator(color: _teal),
                  ),
                )
                    : SecondaryButton(
                  label: 'Continue with Google',
                  leading: const GoogleGlyph(),
                  onPressed: _google,
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Continue as Guest',
                  icon: Icons.person_outline_rounded,
                  onPressed: _guest,
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    TextButton(
                      onPressed: _openSignup,
                      child: const Text(
                        'Sign Up',
                        style: TextStyle(
                          color: _teal,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// SIGNUP SCREEN
// ==================================================

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _loading = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await AuthService.instance.signUpWithEmail(
        _name.text.trim(),
        _email.text.trim(),
        _password.text,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
      showAppSnack(context, 'Account created successfully.');
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleSignup() async {
    setState(() => _googleLoading = true);

    try {
      final signedIn = await AuthService.instance.signInWithGoogle();

      if (!mounted) return;

      if (signedIn) {
        Navigator.of(context).pop();
      } else {
        showAppSnack(context, 'Google sign-in was cancelled.');
      }
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = _mutedColor(context);
    final text = _textColor(context);

    return Scaffold(
      backgroundColor: _pageBg(context),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: _teal,
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Create Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: text,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Create your account to get started',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 14),
                      ),
                      const SizedBox(height: 28),
                      AppTextField(
                        controller: _name,
                        label: 'Full name',
                        icon: Icons.person_outline,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),
                      AppTextField(
                        controller: _email,
                        label: 'Email address',
                        icon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null ||
                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),
                      AppTextField(
                        controller: _password,
                        label: 'Password',
                        icon: Icons.lock_outline,
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),
                      AppTextField(
                        controller: _confirmPassword,
                        label: 'Confirm password',
                        icon: Icons.lock_reset_outlined,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _signup(),
                        validator: (value) {
                          if (value != _password.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: 'Create Account',
                        onPressed: _signup,
                        loading: _loading,
                      ),
                      const SizedBox(height: 22),
                      const OrDivider(text: 'OR'),
                      const SizedBox(height: 18),
                      _googleLoading
                          ? const SizedBox(
                        height: _buttonHeight,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _teal,
                          ),
                        ),
                      )
                          : SecondaryButton(
                        label: 'Continue with Google',
                        leading: const GoogleGlyph(),
                        onPressed: _googleSignup,
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account?',
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                color: _teal,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
