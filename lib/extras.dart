
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core.dart';

// ============================================================
// SHARED DESIGN SYSTEM - THEME AWARE
// ============================================================

Color _primary(BuildContext context) =>
    Theme.of(context).colorScheme.primary;

Color _primaryDark(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Color _mint(BuildContext context) =>
    Theme.of(context).colorScheme.primaryContainer;

Color _surface(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

Color _border(BuildContext context) =>
    Theme.of(context).colorScheme.outlineVariant;

Color _muted(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant;

const Color _red = Color(0xFFD94B55);
const Color _amber = Color(0xFFD99A32);
const Color _green = Color(0xFF219B75);

class _PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final primary = _primary(context);
    final dark = _primaryDark(context);
    final muted = _muted(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: _mint(context),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: primary, size: 25),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: dark,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11, top: 22),
      child: Text(
        title,
        style: TextStyle(
          color: _primaryDark(context),
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border(context)),
      ),
      child: child,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: _primary(context),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EYE CALIBRATION
// ============================================================

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  String phase = 'idle';
  int left = 0;

  String message =
      'Follow the instructions to personalize blink detection.';

  final List<double> _open = [];
  final List<double> _closed = [];

  Timer? _timer;

  bool get _running => phase == 'open' || phase == 'closed';

  Color get _phaseColor {
    switch (phase) {
      case 'closed':
        return _red;
      case 'done':
        return _green;
      case 'fail':
        return _amber;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  double get _progress {
    if (phase == 'done') return 1;
    if (phase == 'open') return (4 - left) / 8;
    if (phase == 'closed') return (8 - left) / 8;
    return 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    EyeService.I.onSample = null;
    Tts.stop();
    super.dispose();
  }

  void _start() {
    if (!EyeService.I.ready) {
      setState(() {
        phase = 'fail';
        message =
        'Camera is not ready. Please return to the home screen and check camera permission.';
      });
      return;
    }

    _timer?.cancel();
    _open.clear();
    _closed.clear();

    setState(() {
      phase = 'open';
      left = 4;
      message = 'Look at the screen and keep your eyes OPEN.';
    });

    EyeService.I.onSample = (value) {
      if (mounted && phase == 'open' && value.isFinite) {
        _open.add(value.clamp(0.0, 1.0));
      }
    };

    unawaited(Tts.cue('Look at the screen with your eyes open'));

    _runPhase(4, _toClosed);
  }

  void _runPhase(int seconds, VoidCallback next) {
    _timer?.cancel();

    setState(() => left = seconds);

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (left > 0) {
          setState(() => left--);
        }

        if (left <= 0) {
          timer.cancel();
          next();
        }
      },
    );
  }

  void _toClosed() {
    if (!mounted) return;

    EyeService.I.onSample = (value) {
      if (mounted && phase == 'closed' && value.isFinite) {
        _closed.add(value.clamp(0.0, 1.0));
      }
    };

    setState(() {
      phase = 'closed';
      message = 'Now close your eyes gently and hold them closed.';
    });

    unawaited(Tts.cue('Close your eyes now'));
    HapticFeedback.mediumImpact();

    _runPhase(4, _finish);
  }

  Future<void> _finish() async {
    EyeService.I.onSample = null;

    if (!mounted) return;

    if (_open.length < 8 || _closed.length < 8) {
      setState(() {
        phase = 'fail';
        message =
        'Not enough eye readings were collected. Keep your face visible, improve lighting and try again. Your previous calibration has not been changed.';
      });
      return;
    }

    final openAverage =
        _open.reduce((a, b) => a + b) / _open.length;

    final sortedClosed = [..._closed]..sort();

    final count = (sortedClosed.length * 0.4)
        .ceil()
        .clamp(1, sortedClosed.length)
        .toInt();

    final closedAverage =
        sortedClosed.take(count).reduce((a, b) => a + b) / count;

    final separation = openAverage - closedAverage;

    if (separation < 0.25 ||
        openAverage <= closedAverage ||
        openAverage < 0.30) {
      setState(() {
        phase = 'fail';
        message =
        'Open-eye and closed-eye readings are too similar. Calibration was NOT saved. Try again with better lighting and keep your face centered.';
      });
      return;
    }

    final threshold = ((openAverage + closedAverage) / 2)
        .clamp(0.15, 0.70)
        .toDouble();

    final settings = AppSettings.I;
    settings.closedThreshold = threshold;
    settings.calibrated = true;

    await settings.save();

    if (!mounted) return;

    setState(() {
      phase = 'done';
      message =
      'Your blink sensitivity has been calibrated successfully.';
    });

    unawaited(Tts.cue('Calibration complete'));
  }

  String get _phaseTitle {
    switch (phase) {
      case 'open':
        return 'Keep your eyes open';
      case 'closed':
        return 'Close your eyes';
      case 'done':
        return 'Calibration complete';
      case 'fail':
        return 'Calibration needs another try';
      default:
        return 'Ready to calibrate?';
    }
  }

  IconData get _phaseIcon {
    switch (phase) {
      case 'open':
        return Icons.visibility_rounded;
      case 'closed':
        return Icons.visibility_off_rounded;
      case 'done':
        return Icons.check_circle_rounded;
      case 'fail':
        return Icons.warning_amber_rounded;
      default:
        return Icons.center_focus_strong_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = _primaryDark(context);
    final muted = _muted(context);
    final primary = _primary(context);
    final mint = _mint(context);
    final page = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        title: const Text(
          'Eye Calibration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: page,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _PageHeader(
                title: 'Calibrate your eyes',
                subtitle:
                'Help BlinkVoice recognize your natural eye movements accurately.',
                icon: Icons.remove_red_eye_rounded,
              ),
              const SizedBox(height: 22),
              _Panel(
                padding: const EdgeInsets.all(17),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Live eye preview',
                            style: TextStyle(
                              color: dark,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: mint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.circle, size: 7, color: _green),
                              SizedBox(width: 6),
                              Text(
                                'Camera',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Column(
                        children: [
                          EyePreview(
                            size: MediaQuery.of(context).size.width - 74,
                          ),
                          const SizedBox(height: 14),
                          const EyeStatus(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: _progress,
                        minHeight: 8,
                        backgroundColor: mint,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(_phaseColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Calibration progress',
                          style: TextStyle(color: muted, fontSize: 11),
                        ),
                        Text(
                          '${(_progress * 100).round()}%',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Panel(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      height: 54,
                      width: 54,
                      decoration: BoxDecoration(
                        color: _phaseColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(
                        _phaseIcon,
                        color: _phaseColor,
                        size: 29,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      _phaseTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _phaseColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontSize: 13,
                        height: 1.55,
                      ),
                    ),
                    if (_running) ...[
                      const SizedBox(height: 18),
                      Text(
                        '$left',
                        style: TextStyle(
                          color: _phaseColor,
                          fontSize: 68,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'SECONDS',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    if (phase == 'done') ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: mint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: _green,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Sensitivity threshold: ${AppSettings.I.closedThreshold.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: dark,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Before you begin',
                      style: TextStyle(
                        color: dark,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _TipRow(
                      icon: Icons.phone_android_rounded,
                      text: 'Keep your phone steady at eye level.',
                    ),
                    const _TipRow(
                      icon: Icons.light_mode_outlined,
                      text: 'Sit in a well-lit environment.',
                    ),
                    const _TipRow(
                      icon: Icons.face_retouching_natural,
                      text: 'Keep your face visible in the camera.',
                    ),
                    const _TipRow(
                      icon: Icons.accessibility_new_rounded,
                      text: 'Blink naturally. Do not strain your eyes.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const DebugOverlay(),
              const SizedBox(height: 18),
              if (!_running)
                _ActionButton(
                  label: phase == 'idle' ? 'START CALIBRATION' : 'TRY AGAIN',
                  icon: phase == 'done'
                      ? Icons.refresh_rounded
                      : Icons.play_arrow_rounded,
                  onPressed: _start,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Icon(icon, size: 19, color: _primary(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: _muted(context),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// EMERGENCY SCREEN
// ============================================================

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  int count = 5;
  bool sent = false;
  bool _sendingSms = false;
  String status = '';

  Timer? _countdown;
  Timer? _alarm;
  Timer? _voice;

  StreamSubscription<BlinkEvent>? _subscription;

  @override
  void initState() {
    super.initState();

    _subscription = EyeService.I.events.listen((event) {
      if (event == BlinkEvent.back && !sent && mounted) {
        _countdown?.cancel();
        Navigator.pop(context);
      }
    });

    _countdown = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() => count--);

        if (count <= 0) {
          timer.cancel();
          _fire();
        }
      },
    );
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _alarm?.cancel();
    _voice?.cancel();
    _subscription?.cancel();
    Tts.stop();
    super.dispose();
  }

  String get _messageBase =>
      'Emergency! ${AppSettings.I.userName} needs help.';

  Future<void> _fire() async {
    if (!mounted || sent) return;

    setState(() {
      sent = true;
      status = 'Emergency alert active. Preparing location...';
    });

    _alarm = Timer.periodic(
      const Duration(milliseconds: 1200),
          (_) {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      },
    );

    unawaited(Tts.cue('Emergency! ${AppSettings.I.userName} needs help!'));

    _voice = Timer.periodic(
      const Duration(seconds: 8),
          (_) => Tts.cue(
        'Emergency! ${AppSettings.I.userName} needs help!',
      ),
    );

    await _sendSms();
  }

  Future<String> _getLocation() async {
    try {
      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return '';
      }

      if (!await Geolocator.isLocationServiceEnabled()) {
        return '';
      }

      final position =
          await Geolocator.getLastKnownPosition() ??
              await Geolocator.getCurrentPosition().timeout(
                const Duration(seconds: 8),
              );

      return 'https://maps.google.com/?q=${position.latitude},${position.longitude}';
    } catch (_) {
      return '';
    }
  }

  Future<void> _sendSms() async {
    if (_sendingSms) return;

    _sendingSms = true;

    try {
      final contacts = AppSettings.I.contacts;

      if (contacts.isEmpty) {
        if (mounted) {
          setState(() {
            status = 'No caregiver saved. Add an emergency contact in Settings.';
          });
        }
        return;
      }

      final location = await _getLocation();

      final message = location.isEmpty
          ? _messageBase
          : '$_messageBase Location: $location';

      final numbers = contacts
          .map((contact) => contact['phone'] ?? '')
          .where((number) => number.trim().isNotEmpty)
          .join(',');

      if (numbers.isEmpty) {
        if (mounted) {
          setState(() => status = 'No valid caregiver phone number found.');
        }
        return;
      }

      final uri = Uri(
        scheme: 'sms',
        path: numbers,
        queryParameters: {'body': message},
      );

      final opened = await launchUrl(uri);

      if (!mounted) return;

      setState(() {
        status = !opened
            ? 'Could not open your Messages app.'
            : location.isEmpty
            ? 'Message prepared. Location is unavailable. Press SEND in Messages.'
            : 'Message and location prepared. Press SEND in Messages.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => status = 'Could not open your Messages app.');
      }
    } finally {
      _sendingSms = false;
    }
  }

  Future<void> _callCaregiver() async {
    final contacts = AppSettings.I.contacts;
    if (contacts.isEmpty) return;

    final phone = contacts.first['phone'] ?? '';
    if (phone.trim().isEmpty) return;

    try {
      await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open phone app.')),
        );
      }
    }
  }

  void _stopAlarm() {
    _alarm?.cancel();
    _voice?.cancel();
    Tts.stop();

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Emergency screen deliberately stays red in both themes.
      backgroundColor: const Color(0xFF3B0A0A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height - 60,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 24),
                Container(
                  height: 92,
                  width: 92,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 55,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  sent ? 'EMERGENCY ACTIVE' : 'Emergency alert',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  sent
                      ? 'Your emergency alert is being prepared.'
                      : 'An emergency alert will start in',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
                if (!sent) ...[
                  const SizedBox(height: 10),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 84,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'SECONDS',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 2,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    status.isEmpty
                        ? 'You can cancel this alert before the countdown ends.'
                        : status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 23),
                if (!sent) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 53,
                    child: FilledButton(
                      onPressed: () {
                        _countdown?.cancel();
                        Navigator.pop(context);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF991B1B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        'CANCEL ALERT',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'You can also use the BACK blink to cancel.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
                if (sent) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _callCaregiver,
                      icon: const Icon(Icons.call),
                      label: const Text('CALL CAREGIVER'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _sendingSms ? null : _sendSms,
                      icon: const Icon(
                        Icons.sms_outlined,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'PREPARE SMS AGAIN',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'SMS is opened in your Messages app. You must press SEND to deliver it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFFFE8E8),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _stopAlarm,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFDADA),
                        foregroundColor: const Color(0xFF991B1B),
                      ),
                      child: const Text(
                        'STOP ALARM & CLOSE',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CAREGIVER MODE
// ============================================================

class CaregiverModeScreen extends StatefulWidget {
  const CaregiverModeScreen({super.key});

  @override
  State<CaregiverModeScreen> createState() =>
      _CaregiverModeScreenState();
}

class _CaregiverModeScreenState extends State<CaregiverModeScreen> {
  final settings = AppSettings.I;

  final String lastMessage = 'No recent message available.';
  final String connectionMessage =
      'Connection status is based on this device session.';

  Future<void> _addContact() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add caregiver'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Caregiver name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '+92...',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    phoneController.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save contact'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      setState(() {
        settings.contacts.add({
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
        });
      });
      await settings.save();
    }

    nameController.dispose();
    phoneController.dispose();
  }

  Future<void> _call(String phone) async {
    if (phone.trim().isEmpty) return;

    try {
      await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open phone app.')),
        );
      }
    }
  }

  Future<void> _sendMessage(String phone, String message) async {
    if (phone.trim().isEmpty) return;

    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: {'body': message},
    );

    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open Messages app.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = settings.contacts;
    final patientName = settings.userName.trim().isEmpty
        ? 'BlinkVoice Patient'
        : settings.userName.trim();

    final primaryContact = contacts.isEmpty ? null : contacts.first;

    final dark = _primaryDark(context);
    final muted = _muted(context);
    final primary = _primary(context);
    final mint = _mint(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Caregiver Mode',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: dark,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            const _PageHeader(
              title: 'Caregiver space',
              subtitle:
              'View patient details and access important communication tools.',
              icon: Icons.people_alt_rounded,
            ),
            const SizedBox(height: 22),
            _Panel(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    height: 58,
                    width: 58,
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: primary,
                      size: 31,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PATIENT PROFILE',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          patientName,
                          style: TextStyle(
                            color: dark,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'BlinkVoice user',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _SectionTitle('PATIENT CONNECTION'),
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 11,
                        width: 11,
                        decoration: const BoxDecoration(
                          color: _green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'This device session',
                          style: TextStyle(
                            color: dark,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const Text(
                        'Local',
                        style: TextStyle(
                          color: _green,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    connectionMessage,
                    style: TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'A remote caregiver connection requires a backend connection and is not active yet.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const _SectionTitle('LAST COMMUNICATION'),
            _Panel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent patient message',
                          style: TextStyle(
                            color: dark,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          lastMessage,
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Message history will appear here when history storage is connected.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _SectionTitle('EMERGENCY STATUS'),
            _Panel(
              child: Row(
                children: [
                  Container(
                    height: 43,
                    width: 43,
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: _green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No active alert in this session',
                          style: TextStyle(
                            color: dark,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Emergency alerts are handled on the patient device.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: _green,
                    size: 22,
                  ),
                ],
              ),
            ),
            const _SectionTitle('CAREGIVER CONTACTS'),
            _Panel(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                children: [
                  if (contacts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: Text(
                        'No caregiver contacts have been added.',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                  for (int i = 0; i < contacts.length; i++) ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: mint,
                        child: Icon(
                          Icons.person_outline,
                          color: primary,
                        ),
                      ),
                      title: Text(
                        contacts[i]['name'] ?? 'Caregiver',
                        style: TextStyle(
                          color: dark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        contacts[i]['phone'] ?? '',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                      trailing: IconButton(
                        onPressed: () =>
                            _call(contacts[i]['phone'] ?? ''),
                        icon: const Icon(
                          Icons.call_rounded,
                          color: _green,
                        ),
                      ),
                    ),
                    if (i != contacts.length - 1)
                      const Divider(height: 1, indent: 65),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.person_add_alt_1_rounded,
                      color: primary,
                    ),
                    title: Text(
                      'Add caregiver',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    trailing: Icon(
                      Icons.add_circle_outline,
                      color: primary,
                    ),
                    onTap: _addContact,
                  ),
                ],
              ),
            ),
            const _SectionTitle('QUICK PATIENT MESSAGES'),
            _Panel(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final phrase in settings.phrases)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: primaryContact == null
                              ? null
                              : () => _sendMessage(
                            primaryContact['phone'] ?? '',
                            phrase,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.message_outlined,
                                  color: primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    phrase,
                                    style: TextStyle(
                                      color: dark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.send_rounded,
                                  color: primary,
                                  size: 17,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (settings.phrases.isEmpty)
                    Text(
                      'Add quick phrases in Settings to see them here.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  if (primaryContact == null && settings.phrases.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        'Add a caregiver contact to prepare messages.',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ActionButton(
              label: 'CALL PRIMARY CAREGIVER',
              icon: Icons.call_rounded,
              onPressed: primaryContact == null
                  ? null
                  : () => _call(primaryContact['phone'] ?? ''),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SETTINGS
// ============================================================

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final settings = AppSettings.I;

  Widget _sectionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border(context)),
      ),
      child: Column(children: children),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
      leading: Container(
        height: 39,
        width: 39,
        decoration: BoxDecoration(
          color: _mint(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _primary(context), size: 21),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: _primaryDark(context),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
        subtitle,
        style: TextStyle(
          color: _muted(context),
          fontSize: 11,
          height: 1.4,
        ),
      ),
      trailing: trailing ??
          Icon(
            Icons.chevron_right_rounded,
            color: _muted(context),
          ),
      onTap: onTap,
    );
  }

  Future<String?> _prompt(
      String title, {
        TextInputType? type,
        String? initialValue,
      }) {
    final controller = TextEditingController(text: initialValue ?? '');

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: type,
          decoration: InputDecoration(
            hintText: 'Enter $title',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    ).then((value) {
      controller.dispose();
      return value;
    });
  }

  Future<void> _editName() async {
    final value = await _prompt(
      'Patient name',
      initialValue: settings.userName,
    );

    if (value == null || value.isEmpty || !mounted) return;

    setState(() => settings.userName = value);
    await settings.save();
  }

  Future<void> _addContact() async {
    final name = await _prompt('Caregiver name');
    if (name == null || name.isEmpty || !mounted) return;

    final phone = await _prompt(
      'Phone number',
      type: TextInputType.phone,
    );

    if (phone == null || phone.isEmpty || !mounted) return;

    setState(() {
      settings.contacts.add({
        'name': name,
        'phone': phone,
      });
    });

    await settings.save();
  }

  Future<void> _addPhrase() async {
    final value = await _prompt('New quick phrase');

    if (value == null || value.isEmpty || !mounted) return;

    setState(() => settings.phrases.add(value));
    await settings.save();
  }

  Future<void> _save() async {
    await settings.save();
  }

  Widget _slider({
    required String title,
    required String value,
    required double current,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    final safeMax = max > min ? max : min + 1;
    final safeValue = current.clamp(min, safeMax).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _primaryDark(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: _primary(context),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Slider(
            value: safeValue,
            min: min,
            max: safeMax,
            divisions: divisions,
            activeColor: _primary(context),
            onChanged: (value) {
              setState(() => onChanged(value));
            },
            onChangeEnd: (_) => _save(),
          ),
        ],
      ),
    );
  }

  Future<void> _changeLanguage(String? value) async {
    if (value == null) return;
    await settings.setLanguage(value);
    if (mounted) setState(() {});
  }

  Future<void> _changeAppearance(bool value) async {
    await settings.setDarkMode(value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final language = settings.language == 'ur-PK' ? 'ur-PK' : 'en-US';

    final minSelect = settings.selectMinMs.clamp(200, 800);
    final maxSelect = settings.selectMaxMs.clamp(
      minSelect + 100,
      2000,
    );
    final backMinimum = (maxSelect + 100).clamp(1000, 4900);

    final primary = _primary(context);
    final dark = _primaryDark(context);
    final muted = _muted(context);
    final mint = _mint(context);
    final page = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: page,
        foregroundColor: dark,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          const _PageHeader(
            title: 'Your preferences',
            subtitle:
            'Personalize BlinkVoice to make communication comfortable and accessible.',
            icon: Icons.tune_rounded,
          ),
          const _SectionTitle('PROFILE'),
          _sectionCard([
            _tile(
              icon: Icons.person_outline_rounded,
              title: 'Patient name',
              subtitle: settings.userName.isEmpty
                  ? 'Add a name'
                  : settings.userName,
              onTap: _editName,
            ),
          ]),
          const _SectionTitle('LANGUAGE & APPEARANCE'),
          _sectionCard([
            ListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
              leading: Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.translate_rounded,
                  color: primary,
                ),
              ),
              title: Text(
                'App and speech language',
                style: TextStyle(
                  color: dark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                'Choose English or Urdu',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              trailing: DropdownButton<String>(
                value: language,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 'en-US',
                    child: Text('English'),
                  ),
                  DropdownMenuItem(
                    value: 'ur-PK',
                    child: Text('Urdu'),
                  ),
                ],
                onChanged: _changeLanguage,
              ),
            ),
            const Divider(height: 1, indent: 65),
            SwitchListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
              secondary: Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  settings.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: primary,
                ),
              ),
              title: Text(
                'Dark mode',
                style: TextStyle(
                  color: dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                settings.isDarkMode
                    ? 'Dark appearance is selected'
                    : 'Light appearance is selected',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              activeThumbColor: primary,
              value: settings.isDarkMode,
              onChanged: _changeAppearance,
            ),
          ]),
          const _SectionTitle('BLINK & CALIBRATION'),
          _sectionCard([
            _tile(
              icon: Icons.center_focus_strong_rounded,
              title: 'Eye calibration',
              subtitle: settings.calibrated
                  ? 'Calibrated • Threshold ${settings.closedThreshold.toStringAsFixed(2)}'
                  : 'Not calibrated yet',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CalibrationScreen(),
                  ),
                ).then((_) {
                  if (mounted) setState(() {});
                });
              },
            ),
            const Divider(height: 1, indent: 65),
            _slider(
              title: 'Scanning speed',
              value: '${settings.scanMs} ms',
              current: settings.scanMs.toDouble(),
              min: 800,
              max: 4000,
              divisions: 32,
              onChanged: (value) => settings.scanMs = value.round(),
            ),
            _slider(
              title: 'Blink selection minimum',
              value: '${settings.selectMinMs} ms',
              current: settings.selectMinMs.toDouble(),
              min: 200,
              max: 800,
              divisions: 12,
              onChanged: (value) {
                settings.selectMinMs = value.round();
                if (settings.selectMinMs >= settings.selectMaxMs) {
                  settings.selectMaxMs =
                      (settings.selectMinMs + 100).clamp(300, 2000);
                }
                if (settings.backMs <= settings.selectMaxMs) {
                  settings.backMs = settings.selectMaxMs + 100;
                }
              },
            ),
            _slider(
              title: 'Blink selection maximum',
              value: '${settings.selectMaxMs} ms',
              current: settings.selectMaxMs.toDouble(),
              min: (minSelect + 100).toDouble(),
              max: 2000,
              divisions: 19,
              onChanged: (value) {
                settings.selectMaxMs = value.round();
                if (settings.backMs <= settings.selectMaxMs) {
                  settings.backMs = settings.selectMaxMs + 100;
                }
              },
            ),
            _slider(
              title: 'Long blink / BACK',
              value: '${settings.backMs} ms',
              current: settings.backMs.toDouble(),
              min: backMinimum.toDouble(),
              max: 5000,
              divisions: 40,
              onChanged: (value) => settings.backMs = value.round(),
            ),
            _slider(
              title: 'Eye closed threshold',
              value: settings.closedThreshold.toStringAsFixed(2),
              current: settings.closedThreshold,
              min: 0.1,
              max: 0.8,
              divisions: 70,
              onChanged: (value) => settings.closedThreshold = value,
            ),
          ]),
          const _SectionTitle('VOICE & SPEECH'),
          _sectionCard([
            _slider(
              title: 'Speech speed',
              value: settings.ttsRate.toStringAsFixed(2),
              current: settings.ttsRate,
              min: 0.2,
              max: 0.9,
              divisions: 14,
              onChanged: (value) => settings.ttsRate = value,
            ),
            const Divider(height: 1, indent: 65),
            _tile(
              icon: Icons.record_voice_over_rounded,
              title: 'Test voice',
              subtitle: 'Listen to a sample message',
              trailing: Icon(
                Icons.play_circle_outline_rounded,
                color: primary,
              ),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);

                final sample = settings.language == 'ur-PK'
                    ? 'السلام علیکم، یہ آواز کا ٹیسٹ ہے'
                    : 'Hello, this is a BlinkVoice speech test.';

                final error = await Tts.speak(sample);

                if (!mounted) return;

                if (error != null) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(error)),
                  );
                }
              },
            ),
          ]),
          const _SectionTitle('CAREGIVER & EMERGENCY'),
          _sectionCard([
            _tile(
              icon: Icons.people_alt_outlined,
              title: 'Caregiver contacts',
              subtitle: '${settings.contacts.length} saved contact(s)',
              onTap: _addContact,
            ),
            for (int i = 0; i < settings.contacts.length; i++) ...[
              const Divider(height: 1, indent: 65),
              ListTile(
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 15),
                leading: Icon(
                  Icons.contact_phone_outlined,
                  color: primary,
                ),
                title: Text(
                  settings.contacts[i]['name'] ?? 'Caregiver',
                  style: TextStyle(
                    color: dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  settings.contacts[i]['phone'] ?? '',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                trailing: IconButton(
                  onPressed: () async {
                    setState(() => settings.contacts.removeAt(i));
                    await settings.save();
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: _red,
                  ),
                ),
              ),
            ],
            const Divider(height: 1, indent: 65),
            _tile(
              icon: Icons.shield_outlined,
              title: 'Emergency preferences',
              subtitle:
              'Manage contacts above. Emergency countdown is 5 seconds.',
              trailing: Icon(
                Icons.info_outline_rounded,
                color: muted,
              ),
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Emergency preferences'),
                    content: const Text(
                      'BlinkVoice uses a 5-second cancellation countdown. '
                          'After activation, it can prepare an SMS with your '
                          'location. You must press SEND in your Messages app '
                          'to deliver it.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Got it'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ]),
          const _SectionTitle('QUICK PHRASES'),
          _sectionCard([
            for (int i = 0; i < settings.phrases.length; i++) ...[
              ListTile(
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 15),
                leading: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: primary,
                ),
                title: Text(
                  settings.phrases[i],
                  style: TextStyle(
                    color: dark,
                    fontSize: 12,
                  ),
                ),
                trailing: IconButton(
                  onPressed: () async {
                    setState(() => settings.phrases.removeAt(i));
                    await settings.save();
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: _red,
                  ),
                ),
              ),
              if (i != settings.phrases.length - 1)
                const Divider(height: 1, indent: 65),
            ],
            _tile(
              icon: Icons.add_circle_outline_rounded,
              title: 'Add a quick phrase',
              onTap: _addPhrase,
            ),
          ]),
          const _SectionTitle('ADVANCED'),
          _sectionCard([
            SwitchListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 15),
              secondary: Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.bug_report_outlined,
                  color: primary,
                ),
              ),
              title: Text(
                'Debug overlay',
                style: TextStyle(
                  color: dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Show eye values and test controls',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              activeThumbColor: primary,
              value: settings.debug,
              onChanged: (value) async {
                setState(() => settings.debug = value);
                await settings.save();
              },
            ),
            const Divider(height: 1, indent: 65),
            _tile(
              icon: Icons.info_outline_rounded,
              title: 'About BlinkVoice',
              subtitle: 'App information and purpose',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'BlinkVoice',
                  applicationVersion: '1.0.0',
                  applicationIcon: Icon(
                    Icons.remove_red_eye_rounded,
                    color: primary,
                    size: 36,
                  ),
                  children: const [
                    Text(
                      'BlinkVoice is an eye-controlled communication '
                          'application designed to help people with limited '
                          'physical movement communicate using eye blinks '
                          'and text-to-speech.',
                    ),
                  ],
                );
              },
            ),
          ]),
          const SizedBox(height: 22),
          Center(
            child: Text(
              'BlinkVoice  •  Your voice, through your eyes',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
