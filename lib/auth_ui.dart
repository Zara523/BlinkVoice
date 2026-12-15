
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'bv.dart';

// ==================================================
// BLINKVOICE AUTH UI - LIGHT MINT / TEAL DESIGN
// ==================================================

const Color _bg = Color(0xFFF6FAF8);
const Color _mint = Color(0xFFE5F4EF);
const Color _teal = Color(0xFF087F73);
const Color _tealDark = Color(0xFF075F57);
const Color _text = Color(0xFF183B36);
const Color _muted = Color(0xFF71827E);
const Color _border = Color(0xFFDCEAE5);
const Color _white = Colors.white;

const double _radius = 16;
const double _buttonHeight = 56;

// ==================================================
// SHARED HELPERS
// ==================================================

void showAppSnack(BuildContext context, String message,
    {bool error = false}) {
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
          disabledBackgroundColor: _teal.withOpacity(0.6),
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
          foregroundColor: _text,
          backgroundColor: _white,
          side: const BorderSide(color: _border),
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
    return Row(
      children: [
        const Expanded(child: Divider(color: _border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            text,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ),
        const Expanded(child: Divider(color: _border)),
      ],
    );
  }
}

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
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.isPassword && _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      style: const TextStyle(
        color: _text,
        fontSize: 16,
      ),
      cursorColor: _teal,
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: const TextStyle(color: _muted),
        prefixIcon: Icon(widget.icon, color: _teal),
        suffixIcon: widget.isPassword
            ? IconButton(
          tooltip: _hidden ? 'Show password' : 'Hide password',
          icon: Icon(
            _hidden
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: _muted,
          ),
          onPressed: () {
            setState(() => _hidden = !_hidden);
          },
        )
            : null,
        filled: true,
        fillColor: _white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 19,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: const BorderSide(color: _border),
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
// LOGO WIDGETS - USED ON SPLASH ONLY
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _mint,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Icon(
        Icons.visibility_rounded,
        size: size * 0.58,
        color: _teal,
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
        const Text(
          'BlinkVoice',
          style: TextStyle(
            color: _text,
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
  late final AnimationController _controller =
  AnimationController(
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
    return Scaffold(
      backgroundColor: _bg,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            return Opacity(
              opacity: _controller.value.clamp(0.0, 1.0),
              child: const BlinkLogo(markSize: 90),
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
  State<OnboardingScreen> createState() =>
      _OnboardingScreenState();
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

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: last ? null : _finish,
                child: const Text(
                  'Skip',
                  style: TextStyle(color: _muted),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) {
                  setState(() => _index = i);
                },
                itemBuilder: (_, i) {
                  final slide = _slides[i];

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 155,
                          width: 155,
                          decoration: const BoxDecoration(
                            color: _mint,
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
                          style: const TextStyle(
                            color: _text,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _muted,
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
                    color: i == _index ? _teal : _border,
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
      await _auth.signInWithEmail(
        _email.text.trim(),
        _password.text,
      );
    } on AuthException catch (e) {
      if (mounted) {
        showAppSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (!_online) {
      showAppSnack(
        context,
        'Google sign-in needs internet.',
        error: true,
      );
      return;
    }

    setState(() => _googleLoading = true);

    try {
      await _auth.signInWithGoogle();
    } on AuthException catch (e) {
      if (mounted) {
        showAppSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  void _forgot() {
    final controller = TextEditingController(text: _email.text);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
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
              const Text(
                'Reset password',
                style: TextStyle(
                  color: _text,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Enter your email address.',
                style: TextStyle(color: _muted),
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
                  final nav = Navigator.of(ctx);

                  try {
                    await _auth.sendPasswordReset(
                      controller.text.trim(),
                    );

                    nav.pop();

                    if (mounted) {
                      showAppSnack(
                        context,
                        'Reset link sent. Check your inbox.',
                      );
                    }
                  } on AuthException catch (e) {
                    if (mounted) {
                      showAppSnack(
                        context,
                        e.message,
                        error: true,
                      );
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
      MaterialPageRoute(
        builder: (_) => const SignupScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // LOGIN / SIGN UP TABS
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _teal,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Text(
                                'Log in',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: _openSignup,
                              child: const SizedBox(
                                height: 46,
                                child: Center(
                                  child: Text(
                                    'Sign up',
                                    style: TextStyle(
                                      color: _tealDark,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 34),

                    const Text(
                      'Welcome back',
                      style: TextStyle(
                        color: _text,
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Log in to your account',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 16,
                      ),
                    ),

                    if (!_online) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4DD),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE9C77F),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              color: Color(0xFF9A6B13),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'You are offline. Guest mode is available.',
                                style: TextStyle(
                                  color: _text,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 30),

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

                    const SizedBox(height: 17),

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
                          'Forgot password?',
                          style: TextStyle(
                            color: _teal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    PrimaryButton(
                      label: 'Log in',
                      onPressed: _login,
                      loading: _loading,
                    ),

                    const SizedBox(height: 25),

                    const OrDivider(),

                    const SizedBox(height: 24),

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
                      onPressed: _google,
                    ),

                    const SizedBox(height: 13),

                    SecondaryButton(
                      label: 'Continue as guest',
                      icon: Icons.person_outline_rounded,
                      onPressed: () {
                        _auth.continueAsGuest();
                      },
                    ),

                    const SizedBox(height: 13),

                    const Center(
                      child: Text(
                        'Guest mode works offline.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// SIGN UP SCREEN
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
  final _confirm = TextEditingController();

  final _auth = AuthService.instance;

  bool _loading = false;
  bool _googleLoading = false;
  double _strength = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _measure(String password) {
    var score = 0.0;

    if (password.length >= 6) score += 0.25;
    if (password.length >= 10) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score += 0.25;
    }
    if (RegExp(r'\d').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      score += 0.25;
    }

    setState(() => _strength = score);
  }

  Color get _strengthColor {
    if (_strength <= 0.25) return const Color(0xFFD94B55);
    if (_strength <= 0.5) return const Color(0xFFD99A32);
    return const Color(0xFF219B75);
  }

  Future<void> _signup() async {
    if (!_form.currentState!.validate()) return;

    if (!await _auth.hasInternet()) {
      if (mounted) {
        showAppSnack(
          context,
          'Account creation needs internet. You can continue as guest.',
          error: true,
        );
      }
      return;
    }

    setState(() => _loading = true);

    try {
      await _auth.signUpWithEmail(
        _name.text.trim(),
        _email.text.trim(),
        _password.text,
      );

      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthException catch (e) {
      if (mounted) {
        showAppSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (!await _auth.hasInternet()) {
      if (mounted) {
        showAppSnack(
          context,
          'Google sign-in needs internet.',
          error: true,
        );
      }
      return;
    }

    setState(() => _googleLoading = true);

    try {
      final success = await _auth.signInWithGoogle();

      if (success && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthException catch (e) {
      if (mounted) {
        showAppSnack(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _text,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                height: 46,
                                child: Center(
                                  child: Text(
                                    'Log in',
                                    style: TextStyle(
                                      color: _tealDark,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _teal,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Text(
                                'Sign up',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      'Create account',
                      style: TextStyle(
                        color: _text,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Enter your details below',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 28),

                    AppTextField(
                      controller: _name,
                      label: 'Full name',
                      icon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().length < 2) {
                          return 'Enter your full name';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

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

                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _password,
                      label: 'Password',
                      icon: Icons.lock_outline,
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      onChanged: _measure,
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'Use at least 6 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 10),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: _strength,
                        minHeight: 5,
                        backgroundColor: _border,
                        valueColor: AlwaysStoppedAnimation(
                          _strengthColor,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _confirm,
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
                      label: 'Create account',
                      onPressed: _signup,
                      loading: _loading,
                    ),

                    const SizedBox(height: 25),

                    const OrDivider(),

                    const SizedBox(height: 24),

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
                      onPressed: _google,
                    ),

                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account?',
                          style: TextStyle(color: _muted),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Log in',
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
        ),
      ),
    );
  }
}

// ==================================================
// AUTHENTICATION GATE
// ==================================================

class AuthGate extends StatelessWidget {
  final Widget home;

  const AuthGate({
    super.key,
    required this.home,
  });

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: auth.onboardingSeen,
      builder: (_, seen, __) {
        if (!seen) {
          return const OnboardingScreen();
        }

        return ValueListenableBuilder<bool>(
          valueListenable: auth.isGuest,
          builder: (_, guest, __) {
            return StreamBuilder<User?>(
              stream: auth.authChanges,
              builder: (_, snapshot) {
                if (guest || snapshot.data != null) {
                  return home;
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Scaffold(
                    backgroundColor: _bg,
                    body: Center(
                      child: CircularProgressIndicator(
                        color: _teal,
                      ),
                    ),
                  );
                }

                return const LoginScreen();
              },
            );
          },
        );
      },
    );
  }
}
