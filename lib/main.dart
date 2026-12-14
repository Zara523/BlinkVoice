
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'bv.dart';
import 'auth_service.dart';
import 'auth_ui.dart';
import 'core.dart';
import 'extras.dart';
import 'typing.dart';

// --------------------------------------------------
// APP ENTRY POINT
// --------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Offline-first: the app must still open (guest mode) even if Firebase fails.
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
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: BV.background,
        colorScheme: const ColorScheme.dark(
          primary: BV.purple,
          secondary: BV.cyan,
          surface: BV.surface,
          error: BV.red,
          onPrimary: Colors.white,
          onSecondary: Colors.black,
          onSurface: BV.white,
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
        snackBarTheme: SnackBarThemeData(
          backgroundColor: BV.card,
          contentTextStyle: const TextStyle(color: BV.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: BV.purple,
            foregroundColor: Colors.white,
            disabledBackgroundColor: BV.purpleDark,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: BV.cyan,
          ),
        ),
        dividerColor: Colors.white12,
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

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ------------------------------------------------
  // DASHBOARD ACTION CARD
  // ------------------------------------------------

  Widget _big(
      IconData icon,
      String label,
      String subtitle,
      Color color,
      VoidCallback onTap,
      ) {
    return Material(
      color: BV.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: color.withValues(alpha: 0.32),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 57,
                height: 57,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  icon,
                  size: 31,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: BV.white,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  color: BV.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------
  // LOGOUT
  // ------------------------------------------------

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BV.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(color: BV.white),
        ),
        content: const Text(
          'Are you sure you want to logout from BlinkVoice?',
          style: TextStyle(color: BV.muted),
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
            ),
            child: const Text('LOGOUT'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.instance.signOut();
    }
  }

  // ------------------------------------------------
  // DASHBOARD HEADER
  // ------------------------------------------------

  Widget _header(User? user) {
    final name = AuthService.instance.displayName;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BlinkVoice',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: BV.white,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'SPEAK WITH YOUR EYES',
                style: TextStyle(
                  color: BV.cyan,
                  fontSize: 9,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome, $name',
                style: const TextStyle(
                  fontSize: 15,
                  color: BV.muted,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: BV.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(
              Icons.logout_rounded,
              color: BV.cyan,
              size: 23,
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------
  // CAMERA STATUS CARD
  // ------------------------------------------------

  Widget _cameraCard(EyeService e) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BV.card,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: BV.purple.withValues(alpha: 0.35),
        ),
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
                const Text(
                  'EYE DETECTION',
                  style: TextStyle(
                    color: BV.cyan,
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 9),
                const EyeStatus(),
                const SizedBox(height: 7),
                Text(
                  e.error.isNotEmpty
                      ? e.error
                      : 'Keep phone 30-50 cm from your face.',
                  style: const TextStyle(
                    color: BV.muted,
                    fontSize: 11,
                  ),
                ),
                if (e.error.isNotEmpty)
                  TextButton(
                    onPressed: () => EyeService.I.init(),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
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
  // MAIN DASHBOARD
  // ------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            AppSettings.I,
            EyeService.I,
          ]),
          builder: (context, _) {
            final s = AppSettings.I;
            final e = EyeService.I;
            final user = AuthService.instance.currentUser;

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 15, 18, 25),
              children: [
                _header(user),

                const SizedBox(height: 23),

                // Camera status
                _cameraCard(e),

                // Calibration reminder
                if (!s.calibrated)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BV.amber.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: BV.amber.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: BV.amber,
                          size: 25,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your eyes are not calibrated yet. Complete calibration for better blink detection.',
                            style: TextStyle(
                              color: BV.amber,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 25),

                const Text(
                  'COMMUNICATION TOOLS',
                  style: TextStyle(
                    color: BV.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.8,
                  ),
                ),

                const SizedBox(height: 13),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 13,
                  crossAxisSpacing: 13,
                  childAspectRatio: 1.08,
                  children: [
                    _big(
                      Icons.keyboard_alt_rounded,
                      'TYPE',
                      'Eye-controlled keyboard',
                      BV.cyan,
                          () => _open(const KeyboardScreen()),
                    ),
                    _big(
                      Icons.chat_bubble_outline_rounded,
                      'QUICK PHRASES',
                      'Speak common messages',
                      BV.green,
                          () => _open(const PhrasesScreen()),
                    ),
                    _big(
                      Icons.visibility_rounded,
                      'CALIBRATE',
                      'Personalize eye detection',
                      BV.amber,
                          () => _open(const CalibrationScreen()),
                    ),
                    _big(
                      Icons.settings_rounded,
                      'SETTINGS',
                      'Caregiver controls',
                      BV.purple,
                          () => _open(const SettingsScreen()),
                    ),
                  ],
                ),

                const SizedBox(height: 23),

                // Emergency section
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF9C2945),
                        Color(0xFF601B35),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: BV.red.withValues(alpha: 0.17),
                        blurRadius: 20,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    height: 79,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      onPressed: () => _open(const EmergencyScreen()),
                      icon: const Icon(
                        Icons.warning_amber_rounded,
                        size: 32,
                      ),
                      label: const Text(
                        'EMERGENCY',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Debug information
                const DebugOverlay(),

                const SizedBox(height: 15),

                // Blink guide
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: BV.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: BV.cyan,
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'BLINK GUIDE',
                            style: TextStyle(
                              color: BV.cyan,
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
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const Center(
                  child: Text(
                    'BLINKVOICE  •  ACCESSIBILITY THROUGH TECHNOLOGY',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white30,
                      fontSize: 9,
                      letterSpacing: 0.8,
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
}
