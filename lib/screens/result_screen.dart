import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../models/classification_result.dart';
import '../services/classifier_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/confidence_bar.dart';

class ResultScreen extends StatefulWidget {
  final String imagePath;
  final ClassifierService classifier;

  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.classifier,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with TickerProviderStateMixin {
  List<ClassificationResult>? _results;
  bool _isClassifying = true;
  String? _error;
  late AnimationController _resultAnimController;
  late Animation<double> _resultFadeAnimation;

  @override
  void initState() {
    super.initState();
    _resultAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _resultFadeAnimation = CurvedAnimation(
      parent: _resultAnimController,
      curve: Curves.easeOut,
    );
    _classify();
  }

  Future<void> _classify() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        setState(() {
          _error = 'Không thể đọc ảnh. Vui lòng thử ảnh khác.';
          _isClassifying = false;
        });
        return;
      }

      final results = widget.classifier.classifyImage(image);

      setState(() {
        _results = results;
        _isClassifying = false;
      });
      _resultAnimController.forward();
    } catch (e) {
      setState(() {
        _error = 'Lỗi phân loại: $e';
        _isClassifying = false;
      });
    }
  }

  @override
  void dispose() {
    _resultAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Kết quả phân loại'),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Image preview
                _buildImagePreview(),
                const SizedBox(height: 24),
                // Results
                if (_isClassifying) _buildLoading(),
                if (_error != null) _buildError(),
                if (_results != null) _buildResults(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return Hero(
      tag: 'image_preview',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Image.file(
              File(widget.imagePath),
              width: double.infinity,
              height: 300,
              fit: BoxFit.cover,
            ),
            // Gradient overlay at bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
            // Top result overlay
            if (_results != null && _results!.isNotEmpty)
              Positioned(
                bottom: 12,
                left: 16,
                right: 16,
                child: FadeTransition(
                  opacity: _resultFadeAnimation,
                  child: Row(
                    children: [
                      Text(
                        _results!.first.emoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _results!.first.labelVi,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${(_results!.first.confidence * 100).toStringAsFixed(1)}% độ chính xác',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Column(
        children: [
          CircularProgressIndicator(
            color: AppTheme.accentCyan,
            strokeWidth: 3,
          ),
          SizedBox(height: 20),
          Text(
            'AI đang phân tích ảnh...',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return GlassCard(
      borderColor: AppTheme.accentRed.withValues(alpha: 0.5),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.accentRed, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: AppTheme.accentRed, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return FadeTransition(
      opacity: _resultFadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top result card
          _buildTopResultCard(),
          const SizedBox(height: 20),
          // All results
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bar_chart, color: AppTheme.accentCyan, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Chi tiết phân loại',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ..._results!.asMap().entries.map((entry) {
                  final i = entry.key;
                  final r = entry.value;
                  return ConfidenceBar(
                    label: r.label,
                    labelVi: r.labelVi,
                    emoji: r.emoji,
                    confidence: r.confidence,
                    isTop: i == 0,
                    animationDuration: Duration(milliseconds: 600 + (i * 150)),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopResultCard() {
    final top = _results!.first;
    final color = AppTheme.getCategoryColor(top.label);
    final icon = AppTheme.getCategoryIcon(top.label);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 32, color: color),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kết quả nhận diện',
                  style: TextStyle(
                    fontSize: 12,
                    color: color.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${top.emoji} ${top.labelVi}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          // Confidence circle
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 3),
            ),
            child: Center(
              child: Text(
                '${(top.confidence * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
