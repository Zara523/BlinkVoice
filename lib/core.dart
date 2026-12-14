
import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --------------------------------------------------
// BLINKVOICE THEME COLORS
// --------------------------------------------------

class C {
  static const Color bg = Color(0xFF080A12);
  static const Color card = Color(0xFF171C2D);
  static const Color accent = Color(0xFF27DFFF);
  static const Color purple = Color(0xFF9B5CFF);
  static const Color amber = Color(0xFFFFC857);
  static const Color red = Color(0xFFFF5268);
  static const Color green = Color(0xFF31D69A);
}

// --------------------------------------------------
// APP SETTINGS
// --------------------------------------------------

class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings I = AppSettings._();

  SharedPreferences? _p;

  double closedThreshold = 0.4;
  bool calibrated = false;

  int selectMinMs = 400;
  int selectMaxMs = 1000;
  int backMs = 1500;
  int scanMs = 1500;

  String language = 'en-US';
  double ttsRate = 0.45;

  bool debug = false;
  String userName = 'User';

  List<String> phrases = [];
  List<Map<String, String>> contacts = [];

  Map<String, int> wordCounts = {};
  Map<String, int> bigrams = {};

  static const List<String> defaultPhrases = [
    'Water please',
    'I am in pain',
    'I need the washroom',
    'Call the doctor',
    'Thank you',
    'Yes',
    'No',
    'I am hungry',
  ];

  // ------------------------------------------------
  // LOAD SAVED SETTINGS
  // ------------------------------------------------

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _p = p;

    closedThreshold = p.getDouble('thr') ?? 0.4;
    calibrated = p.getBool('cal') ?? false;

    selectMinMs = p.getInt('selMin') ?? 400;
    selectMaxMs = p.getInt('selMax') ?? 1000;
    backMs = p.getInt('backMs') ?? 1500;
    scanMs = p.getInt('scanMs') ?? 1500;

    language = p.getString('lang') ?? 'en-US';
    ttsRate = p.getDouble('rate') ?? 0.45;

    debug = p.getBool('debug') ?? false;
    userName = p.getString('name') ?? 'User';

    phrases = p.getStringList('phrases') ??
        List<String>.from(defaultPhrases);

    try {
      final decodedContacts =
      jsonDecode(p.getString('contacts') ?? '[]') as List;

      contacts = decodedContacts
          .map((e) => Map<String, String>.from(e as Map))
          .toList();
    } catch (_) {
      contacts = [];
    }

    try {
      wordCounts = Map<String, int>.from(
        jsonDecode(p.getString('wc') ?? '{}') as Map,
      );
    } catch (_) {
      wordCounts = {};
    }

    try {
      bigrams = Map<String, int>.from(
        jsonDecode(p.getString('bg') ?? '{}') as Map,
      );
    } catch (_) {
      bigrams = {};
    }

    notifyListeners();
  }

  // ------------------------------------------------
  // SAVE SETTINGS
  // ------------------------------------------------

  Future<void> save() async {
    final p = _p;

    if (p != null) {
      await p.setDouble('thr', closedThreshold);
      await p.setBool('cal', calibrated);

      await p.setInt('selMin', selectMinMs);
      await p.setInt('selMax', selectMaxMs);
      await p.setInt('backMs', backMs);
      await p.setInt('scanMs', scanMs);

      await p.setString('lang', language);
      await p.setDouble('rate', ttsRate);

      await p.setBool('debug', debug);
      await p.setString('name', userName);

      await p.setStringList('phrases', phrases);
      await p.setString('contacts', jsonEncode(contacts));

      await p.setString('wc', jsonEncode(wordCounts));
      await p.setString('bg', jsonEncode(bigrams));
    }

    notifyListeners();
  }
}

// --------------------------------------------------
// WORD PREDICTION SYSTEM
// --------------------------------------------------

class Predictor {
  static const List<String> base = [
    'i', 'you', 'the', 'to', 'a', 'and', 'is', 'it', 'me', 'my', 'please',
    'water', 'help', 'pain', 'need', 'want', 'thank', 'thanks', 'yes', 'no',
    'doctor', 'nurse', 'food', 'hungry', 'thirsty', 'washroom', 'toilet',
    'medicine', 'tablet', 'hot', 'cold', 'tired', 'sleep', 'bed', 'pillow',
    'blanket', 'light', 'fan', 'door', 'window', 'tv', 'phone', 'call',
    'family', 'mother', 'father', 'brother', 'sister', 'son', 'daughter',
    'wife', 'husband', 'friend', 'come', 'go', 'here', 'there', 'now',
    'later', 'today', 'tomorrow', 'good', 'bad', 'better', 'worse', 'very',
    'not', 'can', 'will', 'have', 'do', 'are', 'am', 'was', 'with', 'for',
    'of', 'in', 'on', 'at', 'this', 'that', 'what', 'when', 'where', 'why',
    'how', 'who', 'sit', 'stand', 'lie', 'turn', 'move', 'open', 'close',
    'stop', 'start', 'more', 'less', 'again', 'sorry', 'love', 'happy',
    'sad', 'scared', 'dizzy', 'breathe', 'cough', 'head', 'chest', 'back',
    'leg', 'arm', 'hand', 'eye', 'tea', 'milk', 'juice', 'rice', 'bread',
    'hospital', 'home', 'outside', 'music', 'prayer', 'hello', 'goodbye',
  ];

  // ------------------------------------------------
  // SUGGEST WORDS
  // ------------------------------------------------

  static List<String> suggest(String text) {
    final s = AppSettings.I;

    final endsSpace = text.isEmpty || text.endsWith(' ');

    final words = text.trim().isEmpty
        ? <String>[]
        : text.trim().split(RegExp(r'\s+'));

    final partial = endsSpace ? '' : words.last;

    final prev = endsSpace
        ? (words.isEmpty ? '' : words.last)
        : (words.length > 1 ? words[words.length - 2] : '');

    final candidates = <String>{
      ...base,
      ...s.wordCounts.keys,
    };

    int score(String word) {
      var result = 0;

      final rank = base.indexOf(word);

      if (rank >= 0) {
        result += base.length - rank;
      }

      result += (s.wordCounts[word] ?? 0) * 20;
      result += (s.bigrams['$prev $word'] ?? 0) * 50;

      return result;
    }

    final list = candidates
        .where((word) => word.startsWith(partial) && word != partial)
        .toList();

    list.sort((a, b) => score(b).compareTo(score(a)));

    return list.take(3).toList();
  }

  // ------------------------------------------------
  // LEARN FROM USER TEXT
  // ------------------------------------------------

  static void learn(String text) {
    final s = AppSettings.I;

    final words = text
        .toLowerCase()
        .split(RegExp(r'[^a-z]+'))
        .where((word) => word.length > 1 || word == 'i' || word == 'a')
        .toList();

    for (int i = 0; i < words.length; i++) {
      s.wordCounts[words[i]] = (s.wordCounts[words[i]] ?? 0) + 1;

      if (i > 0) {
        final key = '${words[i - 1]} ${words[i]}';

        s.bigrams[key] = (s.bigrams[key] ?? 0) + 1;
      }
    }

    s.save();
  }
}

// --------------------------------------------------
// TEXT TO SPEECH
// --------------------------------------------------

class Tts {
  static final FlutterTts _t = FlutterTts();

  // ------------------------------------------------
  // SPEAK USER TEXT
  // ------------------------------------------------

  static Future<String?> speak(String text) async {
    final s = AppSettings.I;

    try {
      await _t.setLanguage(s.language);
      await _t.setSpeechRate(s.ttsRate);
      await _t.setVolume(1.0);
      await _t.setPitch(1.0);

      final available = await _t.isLanguageAvailable(s.language);

      if (available == false) {
        return 'Voice for ${s.language} is not installed. '
            'Install it in phone Settings > Text-to-speech.';
      }

      await _t.speak(text);

      return null;
    } catch (e) {
      return 'Speech error: $e';
    }
  }

  // ------------------------------------------------
  // SPEAK SHORT SYSTEM CUE
  // ------------------------------------------------

  static Future<void> cue(String text) async {
    try {
      await _t.setLanguage('en-US');
      await _t.setSpeechRate(0.5);
      await _t.setVolume(1.0);
      await _t.speak(text);
    } catch (_) {}
  }

  // ------------------------------------------------
  // STOP SPEECH
  // ------------------------------------------------

  static Future<void> stop() async {
    try {
      await _t.stop();
    } catch (_) {}
  }
}

// --------------------------------------------------
// EYE DETECTION SERVICE
// --------------------------------------------------

enum BlinkEvent {
  select,
  back,
  emergency,
}

class EyeService extends ChangeNotifier {
  EyeService._();

  static final EyeService I = EyeService._();

  CameraController? controller;

  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  final StreamController<BlinkEvent> _events =
  StreamController<BlinkEvent>.broadcast();

  Stream<BlinkEvent> get events => _events.stream;

  bool ready = false;
  String error = '';

  bool faceFound = false;
  double openProb = 1.0;

  bool closed = false;
  int closedMs = 0;

  String lastEvent = '-';

  void Function(double)? onSample;

  bool _busy = false;
  bool _initializing = false;

  final List<double> _recent = [];

  DateTime? _closeStart;
  DateTime _lastFace = DateTime.now();

  final List<DateTime> _longs = [];

  // ------------------------------------------------
  // INITIALIZE FRONT CAMERA
  // ------------------------------------------------

  Future<void> init() async {
    if (ready || _initializing) return;

    _initializing = true;

    notifyListeners();

    try {
      final status = await Permission.camera.request();

      if (!status.isGranted) {
        error = status.isPermanentlyDenied
            ? 'Camera permission permanently denied. Enable it in app settings.'
            : 'Camera permission is required.';

        _initializing = false;
        notifyListeners();
        return;
      }

      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        error = 'No camera was found on this device.';
        _initializing = false;
        notifyListeners();
        return;
      }

      final front = cameras.firstWhere(
            (camera) =>
        camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final camera = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await camera.initialize();

      controller = camera;

      await camera.startImageStream(_onFrame);

      ready = true;
      error = '';

      _recent.clear();
      _closeStart = null;
      _longs.clear();
      closed = false;
      closedMs = 0;
      faceFound = false;
    } catch (e) {
      error = 'Camera error: $e';
      ready = false;
    }

    _initializing = false;

    notifyListeners();
  }

  // ------------------------------------------------
  // CONVERT CAMERA FRAME FOR ML KIT
  // ------------------------------------------------

  InputImage? _toInput(CameraImage image) {
    final currentController = controller;

    if (currentController == null) {
      return null;
    }

    final rotation = InputImageRotationValue.fromRawValue(
      currentController.description.sensorOrientation,
    );

    final format = InputImageFormatValue.fromRawValue(
      image.format.raw,
    );

    if (rotation == null ||
        format == null ||
        format != InputImageFormat.nv21 ||
        image.planes.length != 1) {
      return null;
    }

    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(
          image.width.toDouble(),
          image.height.toDouble(),
        ),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  // ------------------------------------------------
  // PROCESS CAMERA FRAME
  // ------------------------------------------------

  Future<void> _onFrame(CameraImage image) async {
    if (_busy) return;

    _busy = true;

    try {
      final input = _toInput(image);

      if (input == null) return;

      final faces = await _detector.processImage(input);

      final now = DateTime.now();

      if (faces.isEmpty) {
        faceFound = false;

        if (_closeStart != null &&
            now.difference(_lastFace).inMilliseconds > 2500) {
          _closeStart = null;
          closed = false;
          closedMs = 0;
        }

        notifyListeners();
        return;
      }

      final face = faces.first;

      final left = face.leftEyeOpenProbability;
      final right = face.rightEyeOpenProbability;

      if (left == null || right == null) return;

      _lastFace = now;

      _recent.add((left + right) / 2);

      if (_recent.length > 3) {
        _recent.removeAt(0);
      }

      openProb =
          _recent.reduce((a, b) => a + b) / _recent.length;

      faceFound = true;

      onSample?.call(openProb);

      _classify(now);

      notifyListeners();
    } catch (_) {
      // Ignore individual frame processing errors.
    } finally {
      _busy = false;
    }
  }

  // ------------------------------------------------
  // CLASSIFY OPEN AND CLOSED EYES
  // ------------------------------------------------

  void _classify(DateTime now) {
    final settings = AppSettings.I;

    final isClosed = openProb < settings.closedThreshold;

    if (isClosed && _closeStart == null) {
      _closeStart = now;
    }

    if (_closeStart != null) {
      closedMs = now.difference(_closeStart!).inMilliseconds;
    }

    if (!isClosed && _closeStart != null) {
      final duration =
          now.difference(_closeStart!).inMilliseconds;

      _closeStart = null;
      closedMs = 0;

      _emitFor(duration, now);
    }

    closed = isClosed;
  }

  // ------------------------------------------------
  // MAP BLINK DURATION TO APP ACTION
  // ------------------------------------------------

  void _emitFor(int milliseconds, DateTime now) {
    final settings = AppSettings.I;

    if (milliseconds >= settings.backMs) {
      _longs.removeWhere(
            (time) =>
        now.difference(time).inMilliseconds > 5000,
      );

      _longs.add(now);

      if (_longs.length >= 3) {
        _longs.clear();

        _fire(BlinkEvent.emergency, milliseconds);
      } else {
        _fire(BlinkEvent.back, milliseconds);
      }
    } else if (milliseconds >= settings.selectMinMs &&
        milliseconds <= settings.selectMaxMs) {
      _fire(BlinkEvent.select, milliseconds);
    } else {
      lastEvent = 'ignored ($milliseconds ms)';
    }
  }

  // ------------------------------------------------
  // SEND BLINK EVENT
  // ------------------------------------------------

  void _fire(BlinkEvent event, int milliseconds) {
    lastEvent = '${event.name} ($milliseconds ms)';

    _events.add(event);
  }

  // ------------------------------------------------
  // MANUAL DEBUG EVENT
  // ------------------------------------------------

  void inject(BlinkEvent event) {
    lastEvent = '${event.name} (manual)';

    _events.add(event);

    notifyListeners();
  }
}

// --------------------------------------------------
// EYE STATUS WIDGET
// --------------------------------------------------

class EyeStatus extends StatelessWidget {
  const EyeStatus({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: EyeService.I,
      builder: (context, _) {
        final e = EyeService.I;

        String label;
        Color color;

        if (!e.ready) {
          label = e.error.isEmpty
              ? 'STARTING CAMERA'
              : 'CAMERA ERROR';

          color = Colors.grey;
        } else if (!e.faceFound) {
          label = 'FACE NOT FOUND';
          color = Colors.grey;
        } else if (e.closed) {
          label = 'EYES CLOSED';
          color = C.red;
        } else {
          label = 'EYES OPEN';
          color = C.green;
        }

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            border: Border.all(
              color: color.withValues(alpha: 0.8),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                color: color,
                size: 13,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// --------------------------------------------------
// EYE CAMERA PREVIEW
// --------------------------------------------------

class EyePreview extends StatelessWidget {
  const EyePreview({
    super.key,
    this.size = 90,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: EyeService.I,
      builder: (context, _) {
        final camera = EyeService.I.controller;

        if (camera == null || !camera.value.isInitialized) {
          return SizedBox(
            width: size,
            height: size,
            child: const Icon(
              Icons.videocam_off,
              color: Colors.white38,
              size: 32,
            ),
          );
        }

        final previewSize = camera.value.previewSize;

        if (previewSize == null) {
          return SizedBox(
            width: size,
            height: size,
            child: const Icon(
              Icons.videocam_off,
              color: Colors.white38,
            ),
          );
        }

        return ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: previewSize.height,
                height: previewSize.width,
                child: CameraPreview(camera),
              ),
            ),
          ),
        );
      },
    );
  }
}

// --------------------------------------------------
// DEBUG OVERLAY
// --------------------------------------------------

class DebugOverlay extends StatelessWidget {
  const DebugOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        EyeService.I,
        AppSettings.I,
      ]),
      builder: (context, _) {
        if (!AppSettings.I.debug) {
          return const SizedBox.shrink();
        }

        final e = EyeService.I;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF101827),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: C.accent.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            children: [
              Text(
                'open=${e.openProb.toStringAsFixed(2)}  '
                    'thr=${AppSettings.I.closedThreshold.toStringAsFixed(2)}  '
                    'closed=${e.closedMs}ms\n'
                    'last: ${e.lastEvent}',
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontFamily: 'monospace',
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      e.inject(BlinkEvent.select);
                    },
                    child: const Text('SELECT'),
                  ),
                  TextButton(
                    onPressed: () {
                      e.inject(BlinkEvent.back);
                    },
                    child: const Text('BACK'),
                  ),
                  TextButton(
                    onPressed: () {
                      e.inject(BlinkEvent.emergency);
                    },
                    child: const Text('EMERGENCY'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
