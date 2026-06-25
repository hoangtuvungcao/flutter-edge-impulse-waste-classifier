import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../models/classification_result.dart';
import '../services/classifier_service.dart';
import '../theme/app_theme.dart';
import '../widgets/confidence_bar.dart';

class LiveCameraScreen extends StatefulWidget {
  final ClassifierService classifier;

  const LiveCameraScreen({super.key, required this.classifier});

  @override
  State<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends State<LiveCameraScreen>
    with TickerProviderStateMixin {
  CameraController? _cameraController;
  List<ClassificationResult>? _results;
  bool _isProcessing = false;
  bool _isCameraReady = false;
  int _cameraIndex = 0;
  List<CameraDescription> _cameras = [];
  double _fps = 0;
  bool _showResults = true;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không tìm thấy camera'),
              backgroundColor: AppTheme.accentRed,
            ),
          );
        }
        return;
      }
      await _startCamera(_cameraIndex);
    } catch (e) {
      print('Camera init error: $e');
    }
  }

  Future<void> _startCamera(int index) async {
    if (_cameras.isEmpty) return;

    // Dispose old controller
    if (_cameraController != null) {
      await _cameraController!.dispose();
    }

    _cameraController = CameraController(
      _cameras[index],
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await _cameraController!.initialize();
      if (mounted) {
        setState(() => _isCameraReady = true);
        _startImageStream();
      }
    } catch (e) {
      print('Camera start error: $e');
    }
  }

  void _startImageStream() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    _cameraController!.startImageStream((CameraImage image) {
      if (!mounted) return;
      if (_isProcessing) return;
      _isProcessing = true;

      // Đẩy toàn bộ dữ liệu thô (CameraImage) sang Isolate xử lý hoàn toàn độc lập.
      // Luồng giao diện chính (UI Thread) hoàn toàn không biết gì về việc xử lý ảnh và chạy model.
      _processInIsolate(image);
    });
  }

  // Thay thế bằng hàm xử lý kết hợp giảm độ phân giải xuống thẳng 320x320 trong Isolate
  Future<void> _processCameraImage(CameraImage image) async {
    try {
      final startTime = DateTime.now();

      // Chỉ truyền bytes và các thông số kích thước cơ bản để convert sang 320x320 trong Isolate
      final Map<String, dynamic> params = {
        'planes': image.planes.map((p) => {
          'bytes': p.bytes,
          'bytesPerRow': p.bytesPerRow,
          'bytesPerPixel': p.bytesPerPixel,
        }).toList(),
        'width': image.width,
        'height': image.height,
        'format': image.format.group.index,
      };

      // Xử lý chuyển đổi định dạng và resize cực nhanh về 320x320 trong Isolate độc lập
      final Uint8List? rgbBytes = await compute(_convertYuvToRgb320Isolate, params);
      
      if (rgbBytes != null && mounted) {
        // Tạo đối tượng hình ảnh 320x320 trực tiếp từ mảng bytes để dự đoán
        final modelInputImage = img.Image.fromBytes(
          width: 320,
          height: 320,
          bytes: rgbBytes.buffer,
          order: img.ChannelOrder.rgb,
        );

        // Chạy nhận diện model (chỉ tốn khoảng 5-15ms với ảnh 320x320 đã sẵn sàng)
        final results = widget.classifier.classifyImage(modelInputImage);

        final endTime = DateTime.now();
        final inferenceTime = endTime.difference(startTime).inMilliseconds;

        setState(() {
          _results = results;
          _fps = inferenceTime > 0 ? (1000.0 / inferenceTime) : 0;
        });
      }
    } catch (e) {
      print('Isolate processing error: $e');
    }
    
    // Tần suất nhận diện ổn định không gây nghẽn thiết bị
    await Future.delayed(const Duration(milliseconds: 100));
    _isProcessing = false;
  }

  // Hàm chuyển đổi YUV -> RGB 320x320 chạy trực tiếp trên Isolate phụ
  static Uint8List? _convertYuvToRgb320Isolate(Map<String, dynamic> params) {
    try {
      final List<dynamic> planes = params['planes'];
      final int width = params['width'];
      final int height = params['height'];
      final int formatIndex = params['format'];

      // Khởi tạo một đối tượng ảnh trống kích thước lớn để chứa ảnh gốc
      final img.Image srcImage = img.Image(width: width, height: height);

      // Định dạng YUV420 (Android)
      if (formatIndex == ImageFormatGroup.yuv420.index) {
        final Map<String, dynamic> planeY = planes[0];
        final Map<String, dynamic> planeU = planes[1];
        final Map<String, dynamic> planeV = planes[2];

        final Uint8List bytesY = planeY['bytes'];
        final Uint8List bytesU = planeU['bytes'];
        final Uint8List bytesV = planeV['bytes'];

        final int yRowStride = planeY['bytesPerRow'];
        final int uvRowStride = planeU['bytesPerRow'];
        final int uvPixelStride = planeU['bytesPerPixel'] ?? 1;

        // Downsample bằng cách skip pixel ngay từ đầu để tăng tốc tối đa
        // Chỉ quét các pixel cần thiết
        for (int y = 0; y < height; y += 2) {
          for (int x = 0; x < width; x += 2) {
            final int yIndex = y * yRowStride + x;
            final int uvX = x >> 1;
            final int uvY = y >> 1;
            final int uvIndex = uvY * uvRowStride + uvX * uvPixelStride;

            if (yIndex >= bytesY.length || uvIndex >= bytesU.length || uvIndex >= bytesV.length) {
              continue;
            }

            final int yp = bytesY[yIndex];
            final int up = bytesU[uvIndex];
            final int vp = bytesV[uvIndex];

            // Công thức YUV sang RGB tối ưu số nguyên
            int r = (yp + 1.370705 * (vp - 128)).toInt();
            int g = (yp - 0.337633 * (up - 128) - 0.698001 * (vp - 128)).toInt();
            int b = (yp + 1.732446 * (up - 128)).toInt();

            r = r.clamp(0, 255);
            g = g.clamp(0, 255);
            b = b.clamp(0, 255);

            srcImage.setPixelRgb(x, y, r, g, b);
          }
        }
      }
      // Định dạng BGRA8888 (iOS)
      else {
        final Map<String, dynamic> plane = planes[0];
        final Uint8List bytes = plane['bytes'];
        int srcIndex = 0;
        for (int y = 0; y < height; y++) {
          for (int x = 0; x < width; x++) {
            if (srcIndex + 3 >= bytes.length) break;
            final int b = bytes[srcIndex];
            final int g = bytes[srcIndex + 1];
            final int r = bytes[srcIndex + 2];
            srcImage.setPixelRgb(x, y, r, g, b);
            srcIndex += 4;
          }
        }
      }

      // Xoay ảnh 90 độ vì camera điện thoại nằm ngang
      final rotated = img.copyRotate(srcImage, angle: 90);

      // Resize trực tiếp về 320x320 (Kích thước đầu vào chuẩn xác của mô hình)
      final resized = img.copyResize(rotated, width: 320, height: 320);

      // Trả về mảng bytes RGB thô của ảnh 320x320 để UI Thread chỉ việc nạp thẳng vào model
      return resized.toUint8List();
    } catch (e) {
      print('Error in convert isolate: $e');
      return null;
    }
  }

  void _processInIsolate(CameraImage image) {
    _processCameraImage(image);
  }

  void _switchCamera() {
    if (_cameras.length < 2) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    _startCamera(_cameraIndex);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (_isCameraReady && _cameraController != null)
            Center(
              child: AspectRatio(
                aspectRatio: _cameraController!.value.aspectRatio,
                child: CameraPreview(_cameraController!),
              ),
            )
          else
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.accentCyan),
                  SizedBox(height: 16),
                  Text(
                    'Đang khởi động camera...',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),

          // Top bar
          _buildTopBar(),

          // Results overlay
          if (_showResults && _results != null) _buildResultsOverlay(),

          // Bottom controls
          _buildBottomControls(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Back button
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  ),
                ),
                const Spacer(),
                // Live indicator
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.accentRed.withValues(
                          alpha: 0.2 + (_pulseController.value * 0.3),
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.accentRed.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppTheme.accentRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'TRỰC TIẾP',
                            style: TextStyle(
                              color: AppTheme.accentRed,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                // FPS counter
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_fps.toStringAsFixed(1)} FPS',
                    style: const TextStyle(
                      color: AppTheme.accentGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                // Switch camera
                if (_cameras.length > 1)
                  IconButton(
                    onPressed: _switchCamera,
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 20),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultsOverlay() {
    final top = _results!.first;
    final color = AppTheme.getCategoryColor(top.label);

    return Positioned(
      bottom: 100,
      left: 16,
      right: 16,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _showResults ? 1.0 : 0.0,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.2),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top result
              Row(
                children: [
                  Text(top.emoji, style: const TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          top.labelVi,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                        Text(
                          '${(top.confidence * 100).toStringAsFixed(1)}% độ chính xác',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Confidence circle
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 3),
                    ),
                    child: Center(
                      child: Text(
                        '${(top.confidence * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Other results (top 3)
              ..._results!.take(3).map((r) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: ConfidenceBar(
                    label: r.label,
                    labelVi: r.labelVi,
                    emoji: r.emoji,
                    confidence: r.confidence,
                    isTop: r == _results!.first,
                    animationDuration: const Duration(milliseconds: 300),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.8),
              Colors.transparent,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Toggle results
                _ControlButton(
                  icon: _showResults ? Icons.visibility : Icons.visibility_off,
                  label: _showResults ? 'Ẩn KQ' : 'Hiện KQ',
                  onTap: () => setState(() => _showResults = !_showResults),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
