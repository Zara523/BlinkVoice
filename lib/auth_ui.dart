import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'bv.dart';

// ==================================================
// widgets/blink_logo.dart
// ==================================================

/// BlinkVoice mark: an almond-shaped eye with an iris and a speech-like
/// highlight. [blink] goes 0 (open) -> 1 (closed) and squashes the eye
/// vertically, so the splash screen can make the logo literally blink.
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
    return CustomPaint(
      size: Size.square(size),
      painter: _EyePainter(blink: blink, withTile: withTile),
    );
  }
}

class _EyePainter extends CustomPainter {
  final double blink;
  final bool withTile;
  _EyePainter({required this.blink, required this.withTile});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);

    if (withTile) {
      final tile = RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(26));
      canvas.drawRRect(tile, Paint()..color = BV.card);
      canvas.drawRRect(
        tile.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = BV.cyan.withOpacity(0.28),
      );
    }

    // squash vertically around the centre to simulate a blink
    final squash = 1 - 0.88 * blink.clamp(0.0, 1.0);
    canvas.translate(50, 50);
    canvas.scale(1, squash);
    canvas.translate(-50, -50);

    final eye = Path()
      ..moveTo(15, 50)
      ..quadraticBezierTo(50, 14, 85, 50)
      ..quadraticBezierTo(50, 86, 15, 50)
      ..close();

    canvas.drawPath(
      eye,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = BV.cyan,
    );

    // iris
    canvas.drawCircle(
      const Offset(50, 50),
      15,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = BV.purple,
    );
    // soft glow + pupil
    canvas.drawCircle(
      const Offset(50, 50),
      9,
      Paint()
        ..color = BV.cyan.withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(const Offset(50, 50), 7, Paint()..color = BV.cyan);
    canvas.drawCircle(
        const Offset(46.5, 46.5), 2.2, Paint()..color = BV.white);
  }

  @override
  bool shouldRepaint(covariant _EyePainter old) =>
      old.blink != blink || old.withTile != withTile;
}

/// Mark + "BlinkVoice" wordmark.
class BlinkLogo extends StatelessWidget {
  final double markSize;
  final bool vertical;
  const BlinkLogo({super.key, this.markSize = 72, this.vertical = true});

  @override
  Widget build(BuildContext context) {
    final word = Text.rich(
      TextSpan(children: [
        const TextSpan(
            text: 'Blink', style: TextStyle(color: BV.white)),
        TextSpan(text: 'Voice', style: TextStyle(color: BV.cyan)),
      ]),
      style: TextStyle(
        fontSize: markSize * 0.42,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
    );
    final mark = BlinkLogoMark(size: markSize);
    return vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: [
            mark,
            SizedBox(height: markSize * 0.22),
            word,
          ])
        : Row(mainAxisSize: MainAxisSize.min, children: [
            mark,
            SizedBox(width: markSize * 0.22),
            word,
          ]);
  }
}

// ==================================================
// widgets/app_widgets.dart
// ==================================================

void showAppSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      backgroundColor: error ? BV.red : BV.surface,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
}

const _radius = 16.0;
const _height = 58.0;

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
      height: _height,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: BV.purple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: BV.purpleDark,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_radius)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.6, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 10)],
                Text(label),
              ]),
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
      height: _height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: BV.white,
          backgroundColor: BV.card,
          side: const BorderSide(color: Colors.white12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_radius)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          if (icon != null) ...[
            Icon(icon, size: 22, color: BV.muted),
            const SizedBox(width: 12)
          ],
          Text(label),
        ]),
      ),
    );
  }
}

/// Google "G" badge. Swap for the official asset if you want the exact logo
/// (https://developers.google.com/identity/branding-guidelines).
class GoogleGlyph extends StatelessWidget {
  const GoogleGlyph({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration:
            const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: const Text('G',
            style: TextStyle(
                color: Color(0xFF4285F4),
                fontWeight: FontWeight.w800,
                fontSize: 16,
                height: 1.1)),
      );
}

class OrDivider extends StatelessWidget {
  final String text;
  const OrDivider({super.key, this.text = 'or continue with'});
  @override
  Widget build(BuildContext context) => Row(children: [
        const Expanded(child: Divider(color: Colors.white12)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(text,
              style: const TextStyle(
                  color: BV.muted, fontSize: 13)),
        ),
        const Expanded(child: Divider(color: Colors.white12)),
      ]);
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
      style: const TextStyle(fontSize: 17),
      cursorColor: BV.cyan,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(widget.icon),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                icon: Icon(_hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
      ),
    );
  }
}

// ==================================================
// screens/splash_screen.dart
// ==================================================

class SplashScreen extends StatefulWidget {
  final Widget next;
  const SplashScreen({super.key, required this.next});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => widget.next,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // 0 -> 1 -> 0 blink between 38% and 55% of the timeline
  double _blink(double t) {
    if (t < 0.38 || t > 0.55) return 0;
    final x = (t - 0.38) / 0.17;
    return x < 0.5 ? x * 2 : (1 - x) * 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final fadeIn = Curves.easeOut.transform((t / 0.25).clamp(0.0, 1.0));
          final textIn =
              Curves.easeOut.transform(((t - 0.5) / 0.25).clamp(0.0, 1.0));
          return SafeArea(
            child: Column(children: [
              const Spacer(flex: 5),
              Opacity(
                opacity: fadeIn,
                child: BlinkLogoMark(size: 124, blink: _blink(t)),
              ),
              const SizedBox(height: 28),
              Opacity(
                opacity: fadeIn,
                child: const Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'Blink'),
                    TextSpan(
                        text: 'Voice',
                        style: TextStyle(color: BV.cyan)),
                  ]),
                  style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8),
                ),
              ),
              const SizedBox(height: 10),
              Opacity(
                opacity: textIn,
                child: const Text('Your Eyes. Your Voice.',
                    style: TextStyle(
                        fontSize: 17,
                        color: BV.muted,
                        letterSpacing: 0.4)),
              ),
              const Spacer(flex: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 96),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: t,
                    minHeight: 3,
                    backgroundColor: BV.surface,
                    valueColor:
                        const AlwaysStoppedAnimation(BV.cyan),
                  ),
                ),
              ),
              const SizedBox(height: 48),
            ]),
          );
        },
      ),
    );
  }
}

// ==================================================
// screens/onboarding_screen.dart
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
  final _page = PageController();
  int _index = 0;

  static const _slides = [
    _Slide(Icons.visibility_outlined, 'Communicate through your eyes',
        'Use only your blinks to choose letters, build words and speak, with no keyboard or touch needed.'),
    _Slide(Icons.psychology_outlined, 'AI reads your blink patterns',
        'Your front camera tells open, partial and closed eyes apart, and everything runs privately on your phone.'),
    _Slide(Icons.record_voice_over_outlined, 'Turn selections into speech',
        'What you type is spoken aloud in English or Urdu, and Quick Phrases and Emergency are always one blink away.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() => AuthService.instance.markOnboardingSeen();

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
              child: TextButton(
                onPressed: last ? null : _finish,
                style: TextButton.styleFrom(
                    foregroundColor: BV.muted,
                    minimumSize: const Size(72, 48)),
                child: Text(last ? '' : 'Skip',
                    style: const TextStyle(fontSize: 16)),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final s = _slides[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 168,
                          height: 168,
                          decoration: BoxDecoration(
                            color: BV.card,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: BV.cyan.withOpacity(0.35)),
                          ),
                          child: Icon(s.icon, size: 76, color: BV.cyan),
                        ),
                        const SizedBox(height: 44),
                        Text(s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                letterSpacing: -0.4)),
                        const SizedBox(height: 16),
                        Text(s.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 17,
                                height: 1.5,
                                color: BV.muted)),
                      ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _index ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? BV.cyan : BV.surface,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: PrimaryButton(
              label: last ? 'Get started' : 'Next',
              onPressed: () => last
                  ? _finish()
                  : _page.nextPage(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic),
            ),
          ),
        ]),
      ),
    );
  }
}

// ==================================================
// screens/login_screen.dart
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
    _auth.hasInternet().then((v) => mounted ? setState(() => _online = v) : null);
    _net = Connectivity().onConnectivityChanged.listen((r) {
      if (mounted) setState(() => _online = !r.contains(ConnectivityResult.none));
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
    if (!_online) return showAppSnack(context, 'No internet. Continue as guest to use BlinkVoice offline.', error: true);
    setState(() => _loading = true);
    try {
      await _auth.signInWithEmail(_email.text, _password.text);
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (!_online) return showAppSnack(context, 'Google sign-in needs internet. Continue as guest instead.', error: true);
    setState(() => _googleLoading = true);
    try {
      await _auth.signInWithGoogle();
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  void _forgot() {
    final c = TextEditingController(text: _email.text);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: BV.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 28, 24, MediaQuery.of(ctx).viewInsets.bottom + 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Reset your password',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Enter your email and we will send you a reset link.',
              style: TextStyle(color: BV.muted, fontSize: 15)),
          const SizedBox(height: 20),
          AppTextField(
              controller: c,
              label: 'Email',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Send reset link',
            onPressed: () async {
              final nav = Navigator.of(ctx);
              try {
                await _auth.sendPasswordReset(c.text);
                nav.pop();
                if (mounted) showAppSnack(context, 'Reset link sent. Check your inbox.');
              } on AuthException catch (e) {
                if (mounted) showAppSnack(context, e.message, error: true);
              }
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: BlinkLogo(markSize: 72)),
                  const SizedBox(height: 32),
                  const Text('Welcome back',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                  const SizedBox(height: 6),
                  const Text('Log in to sync your phrases and settings.',
                      style: TextStyle(fontSize: 16, color: BV.muted)),
                  if (!_online) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BV.amber.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: BV.amber.withOpacity(0.4)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.wifi_off_rounded, color: BV.amber),
                        SizedBox(width: 12),
                        Expanded(
                            child: Text('You are offline. Continue as guest to use BlinkVoice without internet.',
                                style: TextStyle(fontSize: 14, height: 1.35))),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 28),
                  AppTextField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
                        ? 'Enter a valid email address'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _password,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _login(),
                    validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgot,
                      style: TextButton.styleFrom(foregroundColor: BV.cyan, minimumSize: const Size(48, 48)),
                      child: const Text('Forgot password?', style: TextStyle(fontSize: 15)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton(label: 'Log in', onPressed: _login, loading: _loading),
                  const SizedBox(height: 24),
                  const OrDivider(),
                  const SizedBox(height: 24),
                  _googleLoading
                      ? const SizedBox(height: 58, child: Center(child: CircularProgressIndicator(color: BV.cyan)))
                      : SecondaryButton(label: 'Continue with Google', leading: const GoogleGlyph(), onPressed: _google),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'Continue as guest',
                    icon: Icons.person_outline,
                    onPressed: () => _auth.continueAsGuest(),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text('Guest mode works fully offline.\nYour data stays on this phone.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: BV.muted, height: 1.4)),
                  ),
                  const SizedBox(height: 24),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text("Don't have an account?", style: TextStyle(color: BV.muted, fontSize: 15)),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignupScreen())),
                      style: TextButton.styleFrom(foregroundColor: BV.cyan, minimumSize: const Size(48, 48)),
                      child: const Text('Sign up', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// screens/signup_screen.dart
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

  void _measure(String p) {
    var s = 0.0;
    if (p.length >= 6) s += 0.25;
    if (p.length >= 10) s += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) s += 0.25;
    if (RegExp(r'\d').hasMatch(p) && RegExp(r'[^A-Za-z0-9]').hasMatch(p)) s += 0.25;
    setState(() => _strength = s);
  }

  Color get _strengthColor => _strength <= 0.25
      ? BV.red
      : _strength <= 0.5
          ? BV.amber
          : BV.green;

  Future<void> _signup() async {
    if (!_form.currentState!.validate()) return;
    if (!await _auth.hasInternet()) {
      if (mounted) showAppSnack(context, 'Creating an account needs internet. You can continue as guest.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await _auth.signUpWithEmail(_name.text, _email.text, _password.text);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (!await _auth.hasInternet()) {
      if (mounted) showAppSnack(context, 'Google sign-in needs internet.', error: true);
      return;
    }
    setState(() => _googleLoading = true);
    try {
      final ok = await _auth.signInWithGoogle();
      if (ok && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: BlinkLogoMark(size: 64)),
                  const SizedBox(height: 24),
                  const Text('Create your account',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                  const SizedBox(height: 6),
                  const Text('It takes less than a minute.',
                      style: TextStyle(fontSize: 16, color: BV.muted)),
                  const SizedBox(height: 28),
                  AppTextField(
                    controller: _name,
                    label: 'Full name',
                    icon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
                        ? 'Enter a valid email address'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _password,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.next,
                    onChanged: _measure,
                    validator: (v) => (v == null || v.length < 6) ? 'Use at least 6 characters' : null,
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _strength,
                      minHeight: 4,
                      backgroundColor: BV.surface,
                      valueColor: AlwaysStoppedAnimation(_strengthColor),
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
                    validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(label: 'Create account', onPressed: _signup, loading: _loading),
                  const SizedBox(height: 24),
                  const OrDivider(text: 'or sign up with'),
                  const SizedBox(height: 24),
                  _googleLoading
                      ? const SizedBox(height: 58, child: Center(child: CircularProgressIndicator(color: BV.cyan)))
                      : SecondaryButton(label: 'Continue with Google', leading: const GoogleGlyph(), onPressed: _google),
                  const SizedBox(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Already have an account?', style: TextStyle(color: BV.muted, fontSize: 15)),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(foregroundColor: BV.cyan, minimumSize: const Size(48, 48)),
                      child: const Text('Log in', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// screens/auth_gate.dart
// ==================================================

/// Decides what to show: onboarding -> login -> your existing home screen.
/// [home] = your existing main screen (guest and signed-in users both land there).
class AuthGate extends StatelessWidget {
  final Widget home;
  const AuthGate({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: auth.onboardingSeen,
      builder: (_, seen, __) {
        if (!seen) return const OnboardingScreen();
        return ValueListenableBuilder<bool>(
          valueListenable: auth.isGuest,
          builder: (_, guest, __) => StreamBuilder<User?>(
            stream: auth.authChanges,
            builder: (_, snap) {
              if (guest || snap.data != null) return home;
              if (snap.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: SizedBox.shrink());
              }
              return const LoginScreen();
            },
          ),
        );
      },
    );
  }
}
