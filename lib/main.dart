
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'auth_service.dart';
import 'auth_ui.dart';
import 'bv.dart';
import 'core.dart';
import 'extras.dart';
import 'typing.dart';

// --------------------------------------------------
// APP ENTRY POINT
// --------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Offline-first: Firebase failure must not block guest mode.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  await AppSettings.I.load();
  await AuthService.instance.init();

  runApp(const BlinkVoiceApp());
}

// --------------------------------------------------
// MAIN APP
// --------------------------------------------------

class BlinkVoiceApp extends StatelessWidget {
  const BlinkVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BlinkVoice',
      debugShowCheckedModeBanner: false,

      // Professional light mint and teal theme.
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: BV.background,
        colorScheme: const ColorScheme.light(
          primary: BV.teal,
          onPrimary: Colors.white,
          secondary: BV.cyan,
          onSecondary: Colors.white,
          surface: BV.card,
          onSurface: BV.white,
          error: BV.red,
          onError: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: BV.background,
          foregroundColor: BV.white,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: BV.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        cardTheme: CardThemeData(
          color: BV.card,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: BV.border),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: BV.white,
          contentTextStyle: const TextStyle(color: Colors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: BV.surface,
          hintStyle: const TextStyle(color: BV.muted),
          labelStyle: const TextStyle(color: BV.muted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: BV.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: BV.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: BV.teal, width: 1.8),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: BV.teal,
            foregroundColor: Colors.white,
            disabledBackgroundColor: BV.muted,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: BV.teal,
            side: const BorderSide(color: BV.border),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: BV.teal,
          ),
        ),
        dividerColor: BV.border,
        iconTheme: const IconThemeData(color: BV.teal),
      ),

      home: const SplashScreen(
        next: AuthGate(home: HomeScreen()),
      ),
    );
  }
}

// --------------------------------------------------
// DASHBOARD
// --------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<BlinkEvent>? _sub;
  bool _active = true;

  @override
  void initState() {
    super.initState();

    EyeService.I.init();

    _sub = EyeService.I.events.listen((e) {
      if (e == BlinkEvent.emergency && _active && mounted) {
        _open(const EmergencyScreen());
      }
    });
  }

  Future<void> _open(Widget w) async {
    _active = false;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => w),
    );

    _active = true;
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _name() {
    final saved = AppSettings.I.userName.trim();
    if (saved.isNotEmpty && saved != 'User') return saved;
    return AuthService.instance.displayName;
  }

  String _langShort() {
    return AppSettings.I.language.split('-').first.toUpperCase();
  }

  // ------------------------------------------------
  // LOGOUT
  // ------------------------------------------------

  Future<void> _logout() async {
    final guest = AuthService.instance.isGuest.value;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BV.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          guest ? 'Leave guest mode' : 'Logout',
          style: const TextStyle(color: BV.white),
        ),
        content: Text(
          guest
              ? 'You will go back to the login screen. Your saved settings stay on this phone.'
              : 'Are you sure you want to logout from BlinkVoice?',
          style: const TextStyle(color: BV.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: BV.red,
              minimumSize: const Size(110, 48),
            ),
            child: Text(guest ? 'LEAVE' : 'LOGOUT'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.instance.signOut();
    }
  }

  // ------------------------------------------------
  // PROFILE SHEET
  // ------------------------------------------------

  void _profileSheet() {
    final name = _name();
    final email = AuthService.instance.currentUser?.email;
    final guest = AuthService.instance.isGuest.value;

    showModalBottomSheet(
      context: context,
      backgroundColor: BV.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: BV.mint,
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: BV.teal,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: BV.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                guest ? 'Guest account (offline)' : (email ?? 'Signed in'),
                style: const TextStyle(color: BV.muted, fontSize: 14),
              ),
              const SizedBox(height: 18),
              ListTile(
                contentPadding: EdgeInsets.zero,
                minVerticalPadding: 14,
                leading: const Icon(Icons.settings_rounded, color: BV.teal),
                title: const Text(
                  'Settings',
                  style: TextStyle(color: BV.white, fontSize: 16),
                ),
                trailing: const Icon(Icons.chevron_right, color: BV.muted),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _open(const SettingsScreen());
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                minVerticalPadding: 14,
                leading: const Icon(Icons.logout_rounded, color: BV.red),
                title: Text(
                  guest ? 'Leave guest mode' : 'Logout',
                  style: const TextStyle(color: BV.red, fontSize: 16),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _logout();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------
  // HEADER
  // ------------------------------------------------

  Widget _header() {
    return Row(
      children: [
        const BlinkLogoMark(size: 50),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: const TextStyle(color: BV.muted, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                _name(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: BV.white,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _open(const SettingsScreen()),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: BV.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: BV.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language_rounded, size: 18, color: BV.teal),
                const SizedBox(width: 6),
                Text(
                  _langShort(),
                  style: const TextStyle(
                    color: BV.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: _profileSheet,
          child: CircleAvatar(
            radius: 22,
            backgroundColor: BV.mint,
            child: Text(
              _name().isEmpty ? '?' : _name()[0].toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: BV.teal,
                fontSize: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------
  // EYE DETECTION STATUS CARD
  // ------------------------------------------------

  Widget _statusCard(EyeService e) {
    final Color c;
    final String title;
    final String sub;

    if (e.error.isNotEmpty) {
      c = BV.red;
      title = 'Camera unavailable';
      sub = e.error;
    } else if (!e.ready) {
      c = BV.amber;
      title = 'Starting camera...';
      sub = 'Please wait a moment.';
    } else if (!e.faceFound) {
      c = BV.amber;
      title = 'Looking for your face';
      sub = 'Keep the phone 30-50 cm from your face.';
    } else {
      c = BV.green;
      title = 'Eye detection active';
      sub = 'Face detected. Ready for blink input.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BV.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 100,
            height: 105,
            decoration: BoxDecoration(
              color: BV.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: const EyePreview(size: 96),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: c,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                const EyeStatus(),
                const SizedBox(height: 8),
                Text(
                  sub,
                  style: const TextStyle(
                    color: BV.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                if (e.error.isNotEmpty)
                  TextButton(
                    onPressed: () => EyeService.I.init(),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 40),
                    ),
                    child: const Text('Retry camera'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------
  // START COMMUNICATION BUTTON
  // ------------------------------------------------

  Widget _startButton() {
    return SizedBox(
      height: 78,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: BV.teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        onPressed: () => _open(const KeyboardScreen()),
        icon: const Icon(Icons.visibility_rounded, size: 30),
        label: const Text(
          'START COMMUNICATION',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------
  // QUICK ACCESS TILE
  // ------------------------------------------------

  Widget _tile(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: BV.card,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 112,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.38)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, size: 27, color: color),
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BV.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------
  // CALIBRATION CARD
  // ------------------------------------------------

  Widget _calibrationCard(AppSettings s) {
    final done = s.calibrated;
    final color = done ? BV.green : BV.amber;

    return Material(
      color: BV.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _open(const CalibrationScreen()),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  done ? Icons.check_circle_rounded : Icons.tune_rounded,
                  color: color,
                  size: 27,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      done ? 'Eye calibration complete' : 'Calibrate your eyes',
                      style: const TextStyle(
                        color: BV.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      done
                          ? 'Tap to recalibrate anytime.'
                          : 'Recommended for accurate blink detection.',
                      style: const TextStyle(color: BV.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: BV.muted),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------
  // GUEST BANNER
  // ------------------------------------------------

  Widget _guestBanner() {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.instance.isGuest,
      builder: (_, guest, __) {
        if (!guest) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(
            color: BV.mint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BV.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.cloud_off_rounded, color: BV.teal, size: 22),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Guest mode: everything is saved on this phone only.',
                  style: TextStyle(
                    color: BV.white,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => AuthService.instance.signOut(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(64, 44),
                ),
                child: const Text('Log in'),
              ),
            ],
          ),
        );
      },
    );
  }

  // ------------------------------------------------
  // SECTION LABEL
  // ------------------------------------------------

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: BV.muted,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.8,
      ),
    );
  }

  // ------------------------------------------------
  // BOTTOM NAVIGATION
  // ------------------------------------------------

  Widget _bottomBar() {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: BV.surface,
        indicatorColor: BV.mint,
        height: 74,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final on = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? BV.teal : BV.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final on = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 26,
            color: on ? BV.teal : BV.muted,
          );
        }),
      ),
      child: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          switch (i) {
            case 1:
              _open(const KeyboardScreen());
              break;
            case 2:
              _open(const PhrasesScreen());
              break;
            case 3:
              _open(const SettingsScreen());
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.keyboard_alt_outlined),
            selectedIcon: Icon(Icons.keyboard_alt_rounded),
            label: 'Communicate',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Phrases',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN DASHBOARD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: _bottomBar(),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            AppSettings.I,
            EyeService.I,
          ]),
          builder: (context, _) {
            final s = AppSettings.I;
            final e = EyeService.I;

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              children: [
                _header(),
                const SizedBox(height: 20),
                _guestBanner(),
                _statusCard(e),
                const SizedBox(height: 16),
                _startButton(),
                const SizedBox(height: 24),
                _label('QUICK ACCESS'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _tile(
                      Icons.keyboard_alt_rounded,
                      'Type',
                      BV.cyan,
                          () => _open(const KeyboardScreen()),
                    ),
                    const SizedBox(width: 12),
                    _tile(
                      Icons.chat_bubble_outline_rounded,
                      'Phrases',
                      BV.green,
                          () => _open(const PhrasesScreen()),
                    ),
                    const SizedBox(width: 12),
                    _tile(
                      Icons.warning_amber_rounded,
                      'Emergency',
                      BV.red,
                          () => _open(const EmergencyScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _calibrationCard(s),
                const SizedBox(height: 22),
                const DebugOverlay(),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: BV.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: BV.border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: BV.teal,
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'BLINK GUIDE',
                            style: TextStyle(
                              color: BV.teal,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        '• 0.4-1 second blink = SELECT\n'
                            '• Hold 1.5 seconds or more = BACK\n'
                            '• 3 long holds = EMERGENCY',
                        style: TextStyle(
                          color: BV.muted,
                          height: 1.9,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'Your Eyes. Your Voice.',
                    style: TextStyle(
                      color: BV.muted,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
