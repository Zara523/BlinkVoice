
import 'package:flutter/foundation.dart';
import 'package:flutter_litert/flutter_litert.dart';

class EyeModelService {
  Interpreter? _interpreter;

  bool get isLoaded => _interpreter != null;

  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/blinkvoice_final.tflite',
      );

      _interpreter!.allocateTensors();

      final inputTensor = _interpreter!.getInputTensor(0);
      final outputTensor = _interpreter!.getOutputTensor(0);

      debugPrint('========== BLINKVOICE MODEL ==========');
      debugPrint('Model loaded successfully!');
      debugPrint('Input shape: ${inputTensor.shape}');
      debugPrint('Input type: ${inputTensor.type}');
      debugPrint('Output shape: ${outputTensor.shape}');
      debugPrint('Output type: ${outputTensor.type}');
      debugPrint('======================================');
    } catch (e) {
      debugPrint('Model loading failed: $e');
      rethrow;
    }
  }

  void closeModel() {
    _interpreter?.close();
    _interpreter = null;
  }
}
