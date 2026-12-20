import 'package:flutter/foundation.dart';
import 'package:flutter_litert/flutter_litert.dart';

class EyePrediction {
  final String label;
  final double confidence;
  final List<double> scores;

  const EyePrediction({
    required this.label,
    required this.confidence,
    required this.scores,
  });
}

/// Shared TFLite interpreter used by main.dart and EyeService.
class EyeModelService {
  factory EyeModelService() => _instance;
  EyeModelService._internal();
  static final EyeModelService _instance = EyeModelService._internal();

  Interpreter? _interpreter;
  bool _loading = false;

  bool get isLoaded => _interpreter != null;

  static const List<String> labels = ['Open', 'Partial', 'Closed'];

  Future<void> loadModel() async {
    if (_interpreter != null || _loading) return;
    _loading = true;
    try {
      final interpreter = await Interpreter.fromAsset(
        'assets/models/blinkvoice_final.tflite',
      );
      interpreter.allocateTensors();
      _interpreter = interpreter;
      final input = interpreter.getInputTensor(0);
      final output = interpreter.getOutputTensor(0);
      debugPrint('BlinkVoice model input: ${input.shape} ${input.type}');
      debugPrint('BlinkVoice model output: ${output.shape} ${output.type}');
      debugPrint('BlinkVoice AI model loaded successfully.');
    } catch (e) {
      _interpreter = null;
      debugPrint('BlinkVoice AI model load failed: $e');
      rethrow;
    } finally {
      _loading = false;
    }
  }

  EyePrediction predict(List<List<List<double>>> rgbImage) {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('BlinkVoice TFLite model is not loaded.');
    }
    if (rgbImage.length != 96 ||
        rgbImage.any((row) => row.length != 96 ||
            row.any((pixel) => pixel.length != 3))) {
      throw ArgumentError('Model input must be a 96x96 RGB image.');
    }

    // Keep raw RGB values in 0..255. The trained model contains its own
    // Rescaling(1/127.5, offset=-1) layer.
    final input = [rgbImage];
    final output = [List<double>.filled(3, 0.0)];
    interpreter.run(input, output);

    final scores = output.first;
    var bestIndex = 0;
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > scores[bestIndex]) bestIndex = i;
    }

    final confidence = scores[bestIndex];
    final prediction = EyePrediction(
      label: labels[bestIndex],
      confidence: confidence,
      scores: List<double>.unmodifiable(scores),
    );

    debugPrint(
      'BlinkVoice AI: ${prediction.label} '
          '(${(prediction.confidence * 100).toStringAsFixed(1)}%) '
          'scores=${prediction.scores}',
    );
    return prediction;
  }

  void closeModel() {
    _interpreter?.close();
    _interpreter = null;
  }
}
