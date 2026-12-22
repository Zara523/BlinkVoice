
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'eye_model_service.dart';
import 'firebase_options.dart';
import 'auth_service.dart';
import 'auth_ui.dart';
import 'bv.dart';
import 'core.dart';
import 'extras.dart';
import 'typing.dart';
import 'splash_screen.dart';

final EyeModelService eyeModelService = EyeModelService();

// --------------------------------------------------------------
// APP INITIALIZATION
// --------------------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialization
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint('Firebase initialized successfully!');
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  // Screen orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Load app settings
  await AppSettings.I.load();

  // Initialize authentication
  try {
    await AuthService.instance.init();
    debugPrint('BlinkVoice authentication initialized.');
  } catch (e) {
    debugPrint('Authentication initialization error: $e');
  }

  // Load trained TFLite model
  try {
    await eyeModelService.loadModel();
    debugPrint('BlinkVoice AI Model is ready!');
  } catch (e) {
    debugPrint('BlinkVoice AI Model Error: $e');
  }

  runApp(const BlinkVoiceApp());
}

// --------------------------------------------------------------
// THEME CONFIGURATION
// --------------------------------------------------------------

class BlinkVoiceApp extends StatelessWidget {
  const BlinkVoiceApp({super.key});

  ThemeData _lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: BV.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BV.purple,
        primary: BV.purple,
        secondary: BV.cyan,
        surface: BV.card,
        brightness: Brightness.light,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: BV.background,
        foregroundColor: BV.purpleDark,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: BV.card,
        indicatorColor: BV.mint,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: BV.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BV.border),
        ),
      ),
    );
  }

  ThemeData _darkTheme() {
    const darkBackground = Color(0xFF101C1B);
    const darkSurface = Color(0xFF1B2B29);
    const darkCard = Color(0xFF223633);
    const darkText = Color(0xFFE8F4F0);
    const darkMuted = Color(0xFF9BB3AC);
    const darkBorder = Color(0xFF344B46);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BV.purple,
        brightness: Brightness.dark,
        primary: const Color(0xFF55CDB8),
        secondary: const Color(0xFF35BFA7),
        surface: darkSurface,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkText,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: darkSurface,
        indicatorColor: Color(0xFF315B53),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            color: darkText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: darkText),
        bodyMedium: TextStyle(color: darkText),
        bodySmall: TextStyle(color: darkMuted),
        titleLarge: TextStyle(color: darkText),
        titleMedium: TextStyle(color: darkText),
        titleSmall: TextStyle(color: darkText),
      ),
      dividerColor: darkBorder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.I,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'BlinkVoice',
          theme: _lightTheme(),
          darkTheme: _darkTheme(),
          themeMode: AppSettings.I.isDarkMode
              ? ThemeMode.dark
              : ThemeMode.light,

          // Custom BlinkVoice splash screen
          home: const BlinkVoiceSplashScreen(
            next: AuthGate(
              home: HomeScreen(),
            ),
          ),
        );
      },
    );
  }
}

// --------------------------------------------------------------
// DASHBOARD
// --------------------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    unawaited(EyeService.I.init());
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    if (mounted) {
      setState(() {
        _selectedIndex = 0;
      });
    }
  }

  void _onNavigation(int index) {
    if (index == 0) {
      setState(() => _selectedIndex = 0);
      return;
    }

    setState(() => _selectedIndex = index);

    switch (index) {
      case 1:
        _open(const KeyboardScreen());
        break;
      case 2:
        _open(const PhrasesScreen());
        break;
      case 3:
        _open(const CalibrationScreen());
        break;
      case 4:
        _open(const SettingsScreen());
        break;
    }
  }

  void _showProfile() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        final name = AppSettings.I.userName.trim();

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 22),
                CircleAvatar(
                  radius: 32,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.person_rounded,
                    size: 34,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name.isEmpty ? 'BlinkVoice User' : name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 22),
                _profileOption(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _open(const SettingsScreen());
                  },
                ),
                _profileOption(
                  icon: Icons.logout_rounded,
                  title: 'Log out',
                  color: BV.red,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await AuthService.instance.signOut();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.primary;
    final textColor = color ?? theme.colorScheme.onSurface;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: effectiveColor),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 15,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userName = AppSettings.I.userName.trim();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final accentSoft = isDark
        ? const Color(0xFF244A42)
        : BV.mint;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Row(
                children: [
                  Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      color: accentSoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.remove_red_eye_rounded,
                      color: colors.primary,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BlinkVoice',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Your voice, through your eyes',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _showProfile,
                    style: IconButton.styleFrom(
                      backgroundColor: accentSoft,
                      foregroundColor: colors.primary,
                    ),
                    icon: const Icon(Icons.person_outline_rounded),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // GREETING
              Text(
                'Hello${userName.isNotEmpty ? ', $userName' : ''}!',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Ready to communicate today?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 23),

              // EYE DETECTION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: colors.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Eye Detection',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: EyePreview(
                        size: MediaQuery.of(context).size.width - 74,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Center(child: EyeStatus()),
                    const SizedBox(height: 8),
                    Text(
                      'Keep your face in front of the camera '
                          'for accurate blink detection.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // MAIN COMMUNICATION BUTTON
              Material(
                color: colors.primary,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _open(const KeyboardScreen()),
                  child: Padding(
                    padding: const EdgeInsets.all(19),
                    child: Row(
                      children: [
                        Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.keyboard_alt_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Start Communication',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Type using your eye blinks',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 23,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 27),

              // QUICK ACCESS
              Text(
                'Quick Access',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 13),

              Row(
                children: [
                  Expanded(
                    child: _quickCard(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Phrases',
                      subtitle: 'Quick replies',
                      color: BV.cyan,
                      onTap: () => _open(const PhrasesScreen()),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _quickCard(
                      icon: Icons.center_focus_strong_rounded,
                      title: 'Calibration',
                      subtitle: 'Adjust blinks',
                      color: BV.amber,
                      onTap: () => _open(const CalibrationScreen()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _quickCard(
                      icon: Icons.support_agent_rounded,
                      title: 'Caregiver',
                      subtitle: 'Patient support',
                      color: colors.primary,
                      onTap: () => _open(const CaregiverModeScreen()),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _quickCard(
                      icon: Icons.emergency_rounded,
                      title: 'Emergency',
                      subtitle: 'Get help',
                      color: BV.red,
                      onTap: () => _open(const EmergencyScreen()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // GUEST MODE
              ValueListenableBuilder<bool>(
                valueListenable: AuthService.instance.isGuest,
                builder: (context, isGuest, child) {
                  if (!isGuest) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accentSoft,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: colors.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: colors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'You are using BlinkVoice as a guest.',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavigation,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.keyboard_alt_outlined),
            selectedIcon: Icon(Icons.keyboard_alt_rounded),
            label: 'Type',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat_rounded),
            label: 'Phrases',
          ),
          NavigationDestination(
            icon: Icon(Icons.center_focus_strong_outlined),
            selectedIcon: Icon(Icons.center_focus_strong_rounded),
            label: 'Calibration',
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

  // ------------------------------------------------------------
  // QUICK ACCESS CARD
  // ------------------------------------------------------------

  Widget _quickCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: colors.outlineVariant,
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 41,
                width: 41,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
