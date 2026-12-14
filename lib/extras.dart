
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core.dart';

// --------------------------------------------------------------
// CALIBRATION
// --------------------------------------------------------------

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  String phase = 'idle';
  int left = 0;

  String msg =
      'Sit 30–50 cm from the phone in good light.\nPress START.';

  final List<double> _open = [];
  final List<double> _closed = [];

  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    EyeService.I.onSample = null;
    Tts.stop();
    super.dispose();
  }

  void _start() {
    _t?.cancel();
    _open.clear();
    _closed.clear();

    setState(() {
      phase = 'open';
      msg = 'Look at the screen.\nKeep your eyes OPEN.';
    });

    Tts.cue('Look at the screen with your eyes open');

    EyeService.I.onSample = (p) {
      _open.add(p);
    };

    _runPhase(4, _toClosed);
  }

  void _runPhase(int secs, VoidCallback next) {
    _t?.cancel();

    setState(() {
      left = secs;
    });

    _t = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        left--;
      });

      if (left <= 0) {
        timer.cancel();
        next();
      }
    });
  }

  void _toClosed() {
    EyeService.I.onSample = (p) {
      _closed.add(p);
    };

    setState(() {
      phase = 'closed';
      msg = 'CLOSE your eyes firmly\nand hold.';
    });

    Tts.cue('Close your eyes now');
    HapticFeedback.mediumImpact();

    _runPhase(4, _finish);
  }

  Future<void> _finish() async {
    EyeService.I.onSample = null;

    Tts.cue('Open your eyes');

    if (_open.length < 5 || _closed.length < 3) {
      setState(() {
        phase = 'fail';
        msg =
        'Could not track your eyes.\nImprove lighting, keep your face in view, and try again.';
      });
      return;
    }

    final openAvg =
        _open.reduce((a, b) => a + b) / _open.length;

    final cs = [..._closed]..sort();

    final k = (cs.length * 0.4)
        .ceil()
        .clamp(1, cs.length)
        .toInt();

    final closedAvg =
        cs.take(k).reduce((a, b) => a + b) / k;

    final thr = ((openAvg + closedAvg) / 2)
        .clamp(0.15, 0.7)
        .toDouble();

    final settings = AppSettings.I;

    settings.closedThreshold = thr;
    settings.calibrated = true;

    await settings.save();

    if (!mounted) return;

    final weak = (openAvg - closedAvg) < 0.25;

    setState(() {
      phase = 'done';

      msg =
      'Calibration saved!\n'
          'Open: ${openAvg.toStringAsFixed(2)}   '
          'Closed: ${closedAvg.toStringAsFixed(2)}\n'
          'Threshold: ${thr.toStringAsFixed(2)}'
          '${weak ? '\nWeak difference — try better lighting.' : ''}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final running = phase == 'open' || phase == 'closed';

    final color = phase == 'closed'
        ? C.red
        : phase == 'done'
        ? C.green
        : phase == 'fail'
        ? C.amber
        : C.accent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Eye Calibration'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EyePreview(size: 180),

              const SizedBox(height: 16),

              const EyeStatus(),

              const SizedBox(height: 24),

              Text(
                msg,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  height: 1.5,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),

              const SizedBox(height: 16),

              if (running)
                Text(
                  '$left',
                  style: TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),

              const DebugOverlay(),

              const Spacer(),

              if (!running)
                SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: FilledButton(
                    onPressed: _start,
                    child: Text(
                      phase == 'idle' ? 'START CALIBRATION' : 'RECALIBRATE',
                      style: const TextStyle(fontSize: 19),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// EMERGENCY
// --------------------------------------------------------------

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  int count = 5;

  bool sent = false;

  String status = '';

  Timer? _cd;
  Timer? _alarm;
  Timer? _voice;

  StreamSubscription<BlinkEvent>? _sub;

  @override
  void initState() {
    super.initState();

    _sub = EyeService.I.events.listen((event) {
      if (event == BlinkEvent.back && !sent && mounted) {
        Navigator.pop(context);
      }
    });

    _cd = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() {
          count--;
        });

        if (count <= 0) {
          timer.cancel();
          _fire();
        }
      },
    );
  }

  @override
  void dispose() {
    _cd?.cancel();
    _alarm?.cancel();
    _voice?.cancel();
    _sub?.cancel();

    Tts.stop();

    super.dispose();
  }

  String get _msgBase =>
      'Emergency! ${AppSettings.I.userName} needs help.';

  Future<void> _fire() async {
    if (!mounted || sent) return;

    setState(() {
      sent = true;
      status = 'Alarm ON. Getting location...';
    });

    _alarm = Timer.periodic(
      const Duration(milliseconds: 1200),
          (_) {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      },
    );

    Tts.cue(
      'Emergency! ${AppSettings.I.userName} needs help!',
    );

    _voice = Timer.periodic(
      const Duration(seconds: 8),
          (_) {
        Tts.cue(
          'Emergency! ${AppSettings.I.userName} needs help!',
        );
      },
    );

    await _sendSms();
  }

  Future<String> _location() async {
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
    final contacts = AppSettings.I.contacts;

    if (contacts.isEmpty) {
      if (mounted) {
        setState(() {
          status =
          'Alarm ON. No caregiver saved — add one in Settings.';
        });
      }
      return;
    }

    final location = await _location();

    final message = location.isEmpty
        ? _msgBase
        : '$_msgBase Location: $location';

    final numbers = contacts
        .map((contact) => contact['phone'] ?? '')
        .where((number) => number.trim().isNotEmpty)
        .join(',');

    if (numbers.isEmpty) {
      if (mounted) {
        setState(() {
          status = 'No valid caregiver phone number found.';
        });
      }
      return;
    }

    final uri = Uri.parse(
      'sms:$numbers?body=${Uri.encodeComponent(message)}',
    );

    try {
      final opened = await launchUrl(uri);

      if (!mounted) return;

      setState(() {
        status = !opened
            ? 'Could not open messages app.'
            : location.isEmpty
            ? 'Message ready (location unavailable). Press SEND in the messages app.'
            : 'Message with location ready. Press SEND in the messages app.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          status = 'Could not open messages app.';
        });
      }
    }
  }

  Future<void> _call() async {
    final contacts = AppSettings.I.contacts;

    if (contacts.isEmpty) return;

    final phone = contacts.first['phone'] ?? '';

    if (phone.trim().isEmpty) return;

    try {
      await launchUrl(
        Uri.parse('tel:$phone'),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open phone app.'),
          ),
        );
      }
    }
  }

  void _stopAlarm() {
    _alarm?.cancel();
    _voice?.cancel();

    Tts.stop();

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: sent
          ? const Color(0xFF991B1B)
          : const Color(0xFF3B0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 100,
                color: Colors.white,
              ),

              const SizedBox(height: 20),

              Text(
                sent
                    ? 'EMERGENCY ALERT ACTIVE'
                    : 'Sending emergency alert in',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),

              if (!sent)
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 110,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),

              const SizedBox(height: 12),

              Text(
                status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 32),

              if (!sent)
                SizedBox(
                  width: double.infinity,
                  height: 70,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () {
                      _cd?.cancel();
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              if (!sent)
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: Text(
                    'Or hold eyes closed 1.5 seconds to cancel',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),

              if (sent) ...[
                SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: FilledButton.icon(
                    onPressed: _call,
                    icon: const Icon(Icons.call),
                    label: const Text(
                      'CALL CAREGIVER',
                      style: TextStyle(fontSize: 19),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: OutlinedButton.icon(
                    onPressed: _sendSms,
                    icon: const Icon(
                      Icons.sms,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'RESEND SMS',
                      style: TextStyle(
                        fontSize: 19,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: _stopAlarm,
                    child: const Text(
                      'STOP ALARM & CLOSE',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// SETTINGS
// --------------------------------------------------------------

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final s = AppSettings.I;

  Widget _h(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: C.accent,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _slider(
      String title,
      String value,
      double v,
      double min,
      double max,
      int div,
      ValueChanged<double> on,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$title: $value'),

          Slider(
            value: v.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: div,
            onChanged: (x) {
              setState(() {
                on(x);
              });
            },
            onChangeEnd: (_) {
              s.save();
            },
          ),
        ],
      ),
    );
  }

  Future<String?> _prompt(
      String title, {
        TextInputType? type,
      }) {
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: type,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () {
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((value) {
      controller.dispose();
      return value;
    });
  }

  Future<void> _addPhrase() async {
    final value = await _prompt(
      'New phrase (English or Hindi)',
    );

    if (value == null || value.isEmpty || !mounted) return;

    setState(() {
      s.phrases.add(value);
    });

    await s.save();
  }

  Future<void> _addContact() async {
    final name = await _prompt('Caregiver name');

    if (name == null || name.isEmpty || !mounted) return;

    final phone = await _prompt(
      'Phone number (with country code)',
      type: TextInputType.phone,
    );

    if (phone == null || phone.isEmpty || !mounted) return;

    setState(() {
      s.contacts.add({
        'name': name,
        'phone': phone,
      });
    });

    await s.save();
  }

  Future<void> _editName() async {
    final value = await _prompt('User name');

    if (value == null || value.isEmpty || !mounted) return;

    setState(() {
      s.userName = value;
    });

    await s.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Settings'),
      ),

      body: ListView(
        children: [
          _h('USER'),

          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text(
              'User name (used in emergency SMS)',
            ),
            subtitle: Text(s.userName),
            trailing: const Icon(Icons.edit),
            onTap: _editName,
          ),

          ListTile(
            leading: const Icon(Icons.visibility),
            title: const Text('Recalibrate eyes'),
            subtitle: Text(
              s.calibrated
                  ? 'Threshold ${s.closedThreshold.toStringAsFixed(2)}'
                  : 'Not calibrated',
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CalibrationScreen(),
                ),
              );
            },
          ),

          _h('SCANNING & BLINK TIMING'),

          _slider(
            'Scan speed',
            '${s.scanMs} ms',
            s.scanMs.toDouble(),
            800,
            4000,
            32,
                (x) => s.scanMs = x.round(),
          ),

          _slider(
            'Deliberate blink min',
            '${s.selectMinMs} ms',
            s.selectMinMs.toDouble(),
            200,
            800,
            12,
                (x) => s.selectMinMs = x.round(),
          ),

          _slider(
            'Deliberate blink max',
            '${s.selectMaxMs} ms',
            s.selectMaxMs.toDouble(),
            600,
            2000,
            28,
                (x) => s.selectMaxMs = x.round(),
          ),

          _slider(
            'Long closure (BACK) from',
            '${s.backMs} ms',
            s.backMs.toDouble(),
            1000,
            3000,
            20,
                (x) => s.backMs = x.round(),
          ),

          _slider(
            'Eye closed threshold',
            s.closedThreshold.toStringAsFixed(2),
            s.closedThreshold,
            0.1,
            0.8,
            70,
                (x) => s.closedThreshold = x,
          ),

          _h('VOICE'),

          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            trailing: DropdownButton<String>(
              value: s.language,
              items: const [
                DropdownMenuItem(
                  value: 'en-US',
                  child: Text('English'),
                ),
                DropdownMenuItem(
                  value: 'hi-IN',
                  child: Text('Hindi'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  s.language = value;
                });

                s.save();
              },
            ),
          ),

          _slider(
            'Speech speed',
            s.ttsRate.toStringAsFixed(2),
            s.ttsRate,
            0.2,
            0.9,
            14,
                (x) => s.ttsRate = x,
          ),

          ListTile(
            leading: const Icon(Icons.volume_up),
            title: const Text('Test voice'),
            onTap: () async {
              final error = await Tts.speak(
                s.language == 'hi-IN'
                    ? 'नमस्ते, यह एक परीक्षण है'
                    : 'Hello, this is a test',
              );

              if (error != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(error),
                  ),
                );
              }
            },
          ),

          _h('EMERGENCY CONTACTS'),

          for (int i = 0; i < s.contacts.length; i++)
            ListTile(
              leading: const Icon(Icons.person),
              title: Text(s.contacts[i]['name'] ?? ''),
              subtitle: Text(s.contacts[i]['phone'] ?? ''),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: C.red,
                ),
                onPressed: () {
                  setState(() {
                    s.contacts.removeAt(i);
                  });

                  s.save();
                },
              ),
            ),

          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('Add contact'),
            onTap: _addContact,
          ),

          _h('QUICK PHRASES'),

          for (int i = 0; i < s.phrases.length; i++)
            ListTile(
              title: Text(s.phrases[i]),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: C.red,
                ),
                onPressed: () {
                  setState(() {
                    s.phrases.removeAt(i);
                  });

                  s.save();
                },
              ),
            ),

          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('Add phrase'),
            onTap: _addPhrase,
          ),

          _h('DEVELOPER'),

          SwitchListTile(
            secondary: const Icon(Icons.bug_report_outlined),
            title: const Text('Debug overlay'),
            subtitle: const Text(
              'Shows eye values, last event and manual SELECT/BACK buttons',
            ),
            value: s.debug,
            onChanged: (value) {
              setState(() {
                s.debug = value;
              });

              s.save();
            },
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
