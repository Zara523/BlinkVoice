
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'eye_model_service.dart';

// --------------------------------------------------
// BLINKVOICE COLORS
// --------------------------------------------------

class C {
  static const Color bg = Color(0xFFF6FAF9);
  static const Color card = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFF087F73);
  static const Color purple = Color(0xFF35BFA7);
  static const Color amber = Color(0xFFD99A32);
  static const Color red = Color(0xFFD94B55);
  static const Color green = Color(0xFF219B75);

  static const Color surface = Color(0xFFEDF5F2);
  static const Color border = Color(0xFFDCEAE5);
  static const Color text = Color(0xFF173B36);
  static const Color muted = Color(0xFF71827E);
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
  int selectMaxMs = 1400;
  int backMs = 3000;
  int scanMs = 1500;

  String language = 'en-US';
  double ttsRate = 0.45;

  bool debug = false;
  bool isDarkMode = false;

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

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _p = p;

    closedThreshold =
        (p.getDouble('thr') ?? 0.4).clamp(0.15, 0.85).toDouble();

    calibrated = p.getBool('cal') ?? false;

    selectMinMs =
        (p.getInt('selMin') ?? 400).clamp(150, 1200);

    selectMaxMs =
        (p.getInt('selMax') ?? 1400).clamp(300, 2500);

    if (selectMaxMs <= selectMinMs) {
      selectMaxMs =
          (selectMinMs + 500).clamp(300, 2500);
    }

    // BACK duration must be longer than SELECT duration.
    backMs = (p.getInt('backMs') ?? 3000).clamp(1000, 5000);

    if (backMs <= selectMaxMs) {
      backMs = (selectMaxMs + 500).clamp(1000, 5000);
    }

    scanMs = (p.getInt('scanMs') ?? 1500).clamp(900, 5000);

    language = p.getString('lang') ?? 'en-US';

    ttsRate =
        (p.getDouble('rate') ?? 0.45).clamp(0.1, 1.0).toDouble();

    debug = p.getBool('debug') ?? false;
    isDarkMode = p.getBool('darkMode') ?? false;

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
      await p.setBool('darkMode', isDarkMode);
      await p.setString('name', userName);

      await p.setStringList('phrases', phrases);
      await p.setString('contacts', jsonEncode(contacts));

      await p.setString('wc', jsonEncode(wordCounts));
      await p.setString('bg', jsonEncode(bigrams));
    }

    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    isDarkMode = value;
    await save();
  }

  Future<void> setLanguage(String value) async {
    language = value;
    await save();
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

    unawaited(s.save());
  }
}

// --------------------------------------------------
// TEXT TO SPEECH
// --------------------------------------------------

class Tts {
  static final FlutterTts _t = FlutterTts();

  static bool _configured = false;

  static Future<void> _configure() async {
    if (_configured) return;

    await _t.awaitSpeakCompletion(true);
    _configured = true;
  }

  static Future<String?> speak(String text) async {
    final s = AppSettings.I;

    try {
      await _configure();

      await _t.stop();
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

  static Future<void> cue(String text) async {
    try {
      await _configure();

      await _t.stop();
      await _t.setLanguage('en-US');
      await _t.setSpeechRate(0.5);
      await _t.setVolume(1.0);
      await _t.speak(text);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _t.stop();
    } catch (_) {}
  }
}

// --------------------------------------------------
// BLINK EVENTS
// --------------------------------------------------

enum BlinkEvent {
  select,
  back,
  emergency,
}

// --------------------------------------------------
// EYE DETECTION SERVICE
// --------------------------------------------------

class EyeService extends ChangeNotifier {
  EyeService._();

  static final EyeService I = EyeService._();

  CameraController? controller;

  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      enableContours: true,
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

  String aiLabel = 'WAITING';
  double aiConfidence = 0.0;
  String aiStatus = 'Waiting for eye detection';

  int _frameCounter = 0;

  bool closed = false;
  int closedMs = 0;
  String lastEvent = '-';

  void Function(double)? onSample;

  bool _busy = false;
  bool _aiBusy = false;
  bool _initializing = false;

  final List<double> _recent = [];

  DateTime? _closeStart;
  DateTime _lastFace = DateTime.fromMillisecondsSinceEpoch(0);

  final List<DateTime> _longs = [];

  // --------------------------------------------------
  // CAMERA INITIALIZATION
  // --------------------------------------------------

  Future<void> init() async {
    if (ready || _initializing) return;

    _initializing = true;
    error = '';
    notifyListeners();

    CameraController? newCamera;

    try {
      final status = await Permission.camera.request();

      if (!status.isGranted) {
        error = status.isPermanentlyDenied
            ? 'Camera permission permanently denied. Enable it in app settings.'
            : 'Camera permission is required.';
        return;
      }

      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        error = 'No camera was found on this device.';
        return;
      }

      final front = cameras.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      newCamera = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await newCamera.initialize();

      controller = newCamera;

      await newCamera.startImageStream(_onFrame);

      ready = true;
      error = '';
      faceFound = false;
      closed = false;
      closedMs = 0;
      openProb = 1.0;

      _recent.clear();
      _closeStart = null;
      _longs.clear();
      _lastFace = DateTime.now();

      aiStatus = 'Camera started. Finding face...';
    } catch (e) {
      error = 'Camera error: $e';
      ready = false;

      try {
        if (newCamera != null) {
          if (newCamera.value.isStreamingImages) {
            await newCamera.stopImageStream();
          }
          await newCamera.dispose();
        }
      } catch (_) {}

      controller = null;
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // ML KIT INPUT CONVERSION
  // --------------------------------------------------

  InputImage? _toInput(CameraImage image) {
    final currentController = controller;

    if (currentController == null) return null;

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

  // --------------------------------------------------
  // NV21 TO RGB
  // --------------------------------------------------

  img.Image? _nv21ToRgb(CameraImage cameraImage) {
    if (cameraImage.planes.length != 1) return null;

    final plane = cameraImage.planes.first;
    final bytes = plane.bytes;

    final width = cameraImage.width;
    final height = cameraImage.height;

    final rowStride = plane.bytesPerRow;
    final yPlaneLength = rowStride * height;

    if (bytes.length < yPlaneLength) return null;

    final rgb = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yIndex = y * rowStride + x;

        final uvIndex =
            yPlaneLength + (y >> 1) * rowStride + (x >> 1) * 2;

        if (yIndex >= bytes.length ||
            uvIndex + 1 >= bytes.length) {
          return null;
        }

        final yy = bytes[yIndex] & 0xff;
        final vv = (bytes[uvIndex] & 0xff) - 128;
        final uu = (bytes[uvIndex + 1] & 0xff) - 128;

        final c = (yy - 16).clamp(0, 255).toInt();

        final r =
        ((298 * c + 409 * vv + 128) >> 8).clamp(0, 255);

        final g =
        ((298 * c - 100 * uu - 208 * vv + 128) >> 8)
            .clamp(0, 255);

        final b =
        ((298 * c + 516 * uu + 128) >> 8).clamp(0, 255);

        rgb.setPixelRgb(x, y, r, g, b);
      }
    }

    final rotation =
        controller?.description.sensorOrientation ?? 0;

    if (rotation == 0) return rgb;

    return img.copyRotate(rgb, angle: rotation);
  }

  // --------------------------------------------------
  // AI EYE IMAGE PREPARATION
  // --------------------------------------------------

  List<List<List<double>>>? _makeEyeInput(
      img.Image frame,
      List<math.Point<int>> points,
      ) {
    if (points.length < 4) return null;

    final minX =
    points.map((p) => p.x).reduce(math.min).toDouble();

    final maxX =
    points.map((p) => p.x).reduce(math.max).toDouble();

    final minY =
    points.map((p) => p.y).reduce(math.min).toDouble();

    final maxY =
    points.map((p) => p.y).reduce(math.max).toDouble();

    final eyeWidth = maxX - minX;
    final eyeHeight = maxY - minY;

    if (eyeWidth < 2 || eyeHeight < 2) return null;

    final cropSize = math.max(
      24.0,
      math.max(eyeWidth * 1.8, eyeHeight * 2.5),
    ).round();

    final centerX = ((minX + maxX) / 2).round();
    final centerY = ((minY + maxY) / 2).round();

    final left = (centerX - cropSize ~/ 2)
        .clamp(0, frame.width - 1)
        .toInt();

    final top = (centerY - cropSize ~/ 2)
        .clamp(0, frame.height - 1)
        .toInt();

    final right = (left + cropSize)
        .clamp(left + 1, frame.width)
        .toInt();

    final bottom = (top + cropSize)
        .clamp(top + 1, frame.height)
        .toInt();

    final crop = img.copyCrop(
      frame,
      x: left,
      y: top,
      width: right - left,
      height: bottom - top,
    );

    final resized = img.copyResize(
      crop,
      width: 96,
      height: 96,
      interpolation: img.Interpolation.linear,
    );

    return List.generate(
      96,
          (y) => List.generate(96, (x) {
        final pixel = resized.getPixel(x, y);

        return [
          pixel.r.toDouble(),
          pixel.g.toDouble(),
          pixel.b.toDouble(),
        ];
      }),
    );
  }

  // --------------------------------------------------
  // TFLITE AI PREDICTION
  // Diagnostic only: does not control blink selection.
  // --------------------------------------------------

  Future<void> _runAiEyePrediction(
      CameraImage cameraImage,
      Face face,
      ) async {
    if (_aiBusy) return;

    _aiBusy = true;

    try {
      final model = EyeModelService();

      if (!model.isLoaded) {
        aiStatus = 'TFLite model is not loaded';
        return;
      }

      final leftPoints =
          face.contours[FaceContourType.leftEye]?.points;

      final rightPoints =
          face.contours[FaceContourType.rightEye]?.points;

      if ((leftPoints == null || leftPoints.length < 4) &&
          (rightPoints == null || rightPoints.length < 4)) {
        aiStatus = 'Eye contour not detected';
        return;
      }

      final rgbFrame = _nv21ToRgb(cameraImage);

      if (rgbFrame == null) {
        aiStatus = 'RGB conversion failed';
        return;
      }

      final predictions = <EyePrediction>[];

      for (final points in [leftPoints, rightPoints]) {
        if (points == null || points.length < 4) continue;

        final input = _makeEyeInput(rgbFrame, points);

        if (input == null) continue;

        try {
          predictions.add(model.predict(input));
        } catch (e) {
          aiStatus = 'AI prediction error: $e';
          return;
        }
      }

      if (predictions.isEmpty) {
        aiStatus = 'No valid eye crop';
        return;
      }

      final scores = List<double>.generate(
        3,
            (i) =>
        predictions
            .map((p) => p.scores[i])
            .reduce((a, b) => a + b) /
            predictions.length,
      );

      var bestIndex = 0;

      for (int i = 1; i < scores.length; i++) {
        if (scores[i] > scores[bestIndex]) {
          bestIndex = i;
        }
      }

      aiLabel = EyeModelService.labels[bestIndex];
      aiConfidence = scores[bestIndex];

      aiStatus = 'AI active (${predictions.length} eye crop(s))';
    } catch (e) {
      aiStatus = 'AI processing error: $e';
    } finally {
      _aiBusy = false;
    }
  }

  // --------------------------------------------------
  // FACE AND EYE FRAME PROCESSING
  // --------------------------------------------------

  Future<void> _onFrame(CameraImage image) async {
    if (_busy) return;

    _busy = true;

    try {
      final input = _toInput(image);

      if (input == null) {
        aiStatus = 'Camera input format unavailable';
        return;
      }

      final faces = await _detector.processImage(input);
      final now = DateTime.now();

      if (faces.isEmpty) {
        // A single missed frame does not mean face lost.
        if (now.difference(_lastFace).inMilliseconds > 900) {
          if (faceFound) {
            faceFound = false;

            _closeStart = null;
            _recent.clear();
            _longs.clear();

            closed = false;
            closedMs = 0;
            openProb = 1.0;

            aiStatus = 'Face lost. Waiting for face...';
          }
        }

        notifyListeners();
        return;
      }

      final face = faces.first;

      final wasFaceLost = !faceFound;

      _lastFace = now;
      faceFound = true;

      // Reset old blink state when face is detected again.
      if (wasFaceLost) {
        _closeStart = null;
        _recent.clear();
        _longs.clear();

        closed = false;
        closedMs = 0;
        openProb = 1.0;
      }

      final left = face.leftEyeOpenProbability;
      final right = face.rightEyeOpenProbability;

      if (left == null && right == null) {
        aiStatus = 'Face found; eye classification unavailable';
        notifyListeners();
        return;
      }

      final double freshProbability;

      if (left != null && right != null) {
        freshProbability = (left + right) / 2;
      } else {
        freshProbability = left ?? right!;
      }

      _recent.add(freshProbability);

      if (_recent.length > 2) {
        _recent.removeAt(0);
      }

      openProb =
          _recent.reduce((a, b) => a + b) / _recent.length;

      _frameCounter++;

      // TFLite is kept separate from real-time blink selection.
      if (_frameCounter % 8 == 0 && !_aiBusy) {
        unawaited(_runAiEyePrediction(image, face));
      }

      onSample?.call(openProb);

      _classify(now);

      notifyListeners();
    } catch (e) {
      aiStatus = 'Face processing error: $e';
      notifyListeners();
    } finally {
      _busy = false;
    }
  }

  // --------------------------------------------------
  // BLINK CLASSIFICATION
  // --------------------------------------------------

  void _classify(DateTime now) {
    final settings = AppSettings.I;

    final isClosed =
        openProb < settings.closedThreshold;

    if (isClosed && _closeStart == null) {
      _closeStart = now;
    }

    if (_closeStart != null) {
      closedMs =
          now.difference(_closeStart!).inMilliseconds;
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

  // --------------------------------------------------
  // BLINK EVENT DECISION
  // --------------------------------------------------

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

  void _fire(BlinkEvent event, int milliseconds) {
    lastEvent = '${event.name} ($milliseconds ms)';
    _events.add(event);
  }

  // --------------------------------------------------
  // MANUAL DEBUG EVENTS
  // --------------------------------------------------

  void inject(BlinkEvent event) {
    lastEvent = '${event.name} (manual)';
    _events.add(event);
    notifyListeners();
  }

  // --------------------------------------------------
  // CAMERA CLEANUP
  // --------------------------------------------------

  Future<void> disposeService() async {
    try {
      final camera = controller;

      if (camera != null) {
        if (camera.value.isStreamingImages) {
          await camera.stopImageStream();
        }

        await camera.dispose();
      }
    } catch (_) {}

    controller = null;

    ready = false;
    faceFound = false;
    closed = false;

    openProb = 1.0;
    closedMs = 0;

    _closeStart = null;
    _recent.clear();
    _longs.clear();

    _busy = false;
    _aiBusy = false;

    aiStatus = 'Camera stopped';

    // Do not close _detector here.
    // This singleton service may be initialized again.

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
        IconData icon;

        if (!e.ready) {
          label = e.error.isEmpty
              ? 'STARTING CAMERA'
              : 'CAMERA ERROR';

          color = C.muted;
          icon = Icons.videocam_off_rounded;
        } else if (!e.faceFound) {
          label = 'FACE NOT FOUND';
          color = C.amber;
          icon = Icons.face_retouching_off_rounded;
        } else if (e.closed) {
          label = 'EYES CLOSED';
          color = C.red;
          icon = Icons.visibility_off_rounded;
        } else {
          label = 'EYES OPEN';
          color = C.green;
          icon = Icons.visibility_rounded;
        }

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.09),
            border: Border.all(
              color: color.withValues(alpha: 0.35),
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 9),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 0.4,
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

// --------------------------------------------------
// EYE CAMERA PREVIEW - CIRCULAR DESIGN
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

        // Camera unavailable
        if (camera == null || !camera.value.isInitialized) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: C.surface,
              shape: BoxShape.circle,
              border: Border.all(color: C.border),
            ),
            child: const Icon(
              Icons.videocam_off_rounded,
              color: C.muted,
              size: 32,
            ),
          );
        }

        final previewSize = camera.value.previewSize;

        // Preview unavailable
        if (previewSize == null) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: C.surface,
              shape: BoxShape.circle,
              border: Border.all(color: C.border),
            ),
            child: const Icon(
              Icons.videocam_off_rounded,
              color: C.muted,
              size: 32,
            ),
          );
        }

        // Circular camera preview
        return Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: C.accent,
              width: 2,
            ),
          ),
          child: ClipOval(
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
            color: C.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: C.border),
          ),
          child: Column(
            children: [
              Text(
                'open=${e.openProb.toStringAsFixed(2)}  '
                    'thr=${AppSettings.I.closedThreshold.toStringAsFixed(2)}  '
                    'closed=${e.closedMs}ms\n'
                    'AI: ${e.aiLabel} '
                    '(${(e.aiConfidence * 100).toStringAsFixed(1)}%)\n'
                    '${e.aiStatus}\n'
                    'last: ${e.lastEvent}',
                style: const TextStyle(
                  color: C.text,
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
