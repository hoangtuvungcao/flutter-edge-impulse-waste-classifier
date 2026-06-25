import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/classification_result.dart';

/// Service xử lý inference với model TFLite Edge Impulse
class ClassifierService {
  static const String _modelPath = 'assets/models/tflite_learn_1027276_5.tflite';
  static const String _labelsPath = 'assets/models/labels.txt';

  static const int inputSize = 320;

  // Quantization parameters from Edge Impulse model_variables.h
  static const int _outputZeroPoint = -128;
  static const double _outputScale = 0.00390625;

  Interpreter? _interpreter;
  List<String> _labels = [];

  bool get isLoaded => _interpreter != null;

  /// Load model và labels
  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(_modelPath);

      final labelsData = await rootBundle.loadString(_labelsPath);
      _labels = labelsData
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      // Log input/output tensor info
      final inputTensor = _interpreter!.getInputTensor(0);
      final outputTensor = _interpreter!.getOutputTensor(0);
      print('Model loaded successfully!');
      print('Input: ${inputTensor.shape} type=${inputTensor.type}');
      print('Output: ${outputTensor.shape} type=${outputTensor.type}');
      print('Labels: $_labels');
    } catch (e) {
      print('Error loading model: $e');
      rethrow;
    }
  }

  /// Phân loại ảnh từ img.Image
  List<ClassificationResult> classifyImage(img.Image image) {
    if (_interpreter == null) {
      throw Exception('Model chưa được load. Gọi loadModel() trước.');
    }

    // Resize ảnh về 320x320
    final resized = img.copyResize(image, width: inputSize, height: inputSize);

    // Tạo input tensor INT8: [1, 320, 320, 3]
    final input = _imageToInt8Tensor(resized);

    // Tạo output buffer INT8: [1, 6]
    final output = List.filled(1 * _labels.length, 0).reshape([1, _labels.length]);

    // Chạy inference
    _interpreter!.run(input, output);

    // Parse kết quả và dequantize
    return _parseOutput(output[0] as List<int>);
  }

  /// Phân loại ảnh từ bytes (camera stream)
  List<ClassificationResult> classifyFromCameraImage(img.Image image) {
    return classifyImage(image);
  }

  /// Convert img.Image sang INT8 tensor [1, 320, 320, 3]
  /// Edge Impulse image classification: pixel values mapped to INT8
  /// Input quantization: value = (pixel / 255.0 - zeroPoint) / scale
  /// For INT8 model: raw pixel 0-255 maps to -128..127
  List<List<List<List<int>>>> _imageToInt8Tensor(img.Image image) {
    final tensor = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(
          inputSize,
          (x) {
            final pixel = image.getPixel(x, y);
            // Convert 0-255 RGB to INT8 range (-128 to 127)
            return [
              pixel.r.toInt() - 128,
              pixel.g.toInt() - 128,
              pixel.b.toInt() - 128,
            ];
          },
        ),
      ),
    );
    return tensor;
  }

  /// Parse INT8 output, dequantize, và trả về danh sách kết quả sorted
  List<ClassificationResult> _parseOutput(List<int> output) {
    final results = <ClassificationResult>[];

    for (int i = 0; i < _labels.length && i < output.length; i++) {
      // Dequantize: real_value = (quantized_value - zero_point) * scale
      final confidence = (output[i] - _outputZeroPoint) * _outputScale;
      final clampedConfidence = confidence.clamp(0.0, 1.0);

      results.add(
        ClassificationResult.fromLabel(_labels[i], clampedConfidence),
      );
    }

    // Sort theo confidence giảm dần
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results;
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
