import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../services/classifier_service.dart';
import 'result_screen.dart';
import 'live_camera_screen.dart';
import 'dart:math' as math;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ClassifierService _classifier = ClassifierService();
  final ImagePicker _picker = ImagePicker();
  bool _isModelLoaded = false;
  bool _isLoading = false;

  late AnimationController _bubbleController;
  late AnimationController _floatController;
  late AnimationController _pulseController;
  late AnimationController _titleController;

  @override
  void initState() {
    super.initState();
    _bubbleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _floatController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    _titleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      await _classifier.loadModel();
      if (mounted) {
        setState(() => _isModelLoaded = true);
        _bubbleController.forward();
        _titleController.forward();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải model: $e'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_isModelLoaded) return;
    setState(() => _isLoading = true);

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );

      if (image == null) {
        setState(() => _isLoading = false);
        return;
      }

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                ResultScreen(
              imagePath: image.path,
              classifier: _classifier,
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                    CurvedAnimation(
                        parent: animation, curve: Curves.easeOutCubic),
                  ),
                  child: child,
                ),
              );
            },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    }
  }

  void _openLiveCamera() {
    if (!_isModelLoaded) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            LiveCameraScreen(classifier: _classifier),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  void dispose() {
    _bubbleController.dispose();
    _floatController.dispose();
    _pulseController.dispose();
    _titleController.dispose();
    _classifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: _isLoading ? _buildLoading() : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppTheme.accentCyan),
          SizedBox(height: 16),
          Text('Đang xử lý...',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 32),
            _buildHeader(),
            const SizedBox(height: 12),
            _buildModelStatus(),
            const SizedBox(height: 48),
            _buildBubbleMenu(),
            const SizedBox(height: 48),
            _buildCategoriesSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _titleController, curve: Curves.easeOut),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
            parent: _titleController, curve: Curves.easeOutCubic)),
        child: Column(
          children: [
            // Animated logo bubble
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final glow = 0.3 + (_pulseController.value * 0.3);
                return Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentPurple.withValues(alpha: glow),
                        blurRadius: 30 + (_pulseController.value * 10),
                        spreadRadius: 2 + (_pulseController.value * 4),
                      ),
                      BoxShadow(
                        color: AppTheme.accentCyan.withValues(alpha: glow * 0.5),
                        blurRadius: 40,
                        spreadRadius: 1,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.recycling, size: 44, color: Colors.white),
                );
              },
            ),
            const SizedBox(height: 24),
            ShaderMask(
              shaderCallback: (bounds) =>
                  AppTheme.primaryGradient.createShader(bounds),
              child: const Text(
                'Phân Loại Rác Thải',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Chạm vào bong bóng để bắt đầu nhận diện',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModelStatus() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: _isModelLoaded
            ? AppTheme.accentGreen.withValues(alpha: 0.12)
            : AppTheme.accentOrange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: _isModelLoaded
              ? AppTheme.accentGreen.withValues(alpha: 0.35)
              : AppTheme.accentOrange.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Icon(
              _isModelLoaded ? Icons.check_circle : Icons.hourglass_top,
              key: ValueKey(_isModelLoaded),
              size: 16,
              color:
                  _isModelLoaded ? AppTheme.accentGreen : AppTheme.accentOrange,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _isModelLoaded ? 'AI đã sẵn sàng' : 'Đang tải model...',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color:
                  _isModelLoaded ? AppTheme.accentGreen : AppTheme.accentOrange,
            ),
          ),
        ],
      ),
    );
  }

  /// ============ FLOATING BUBBLE MENU ============
  Widget _buildBubbleMenu() {
    return SizedBox(
      height: 320,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Decorative background rings
          _buildBackgroundRings(),

          // Upload bubble (center-top, biggest)
          _buildFloatingBubble(
            index: 0,
            size: 130,
            offsetY: -75,
            offsetX: 0,
            icon: Icons.photo_library_rounded,
            label: 'Tải ảnh',
            subtitle: 'Thư viện',
            gradientColors: const [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
            glowColor: const Color(0xFF8B5CF6),
            onTap: () => _pickImage(ImageSource.gallery),
          ),

          // Camera bubble (bottom-left)
          _buildFloatingBubble(
            index: 1,
            size: 115,
            offsetY: 70,
            offsetX: -95,
            icon: Icons.camera_alt_rounded,
            label: 'Chụp ảnh',
            subtitle: 'Camera',
            gradientColors: const [Color(0xFF06B6D4), Color(0xFF22D3EE)],
            glowColor: const Color(0xFF06B6D4),
            onTap: () => _pickImage(ImageSource.camera),
          ),

          // Live bubble (bottom-right)
          _buildFloatingBubble(
            index: 2,
            size: 115,
            offsetY: 70,
            offsetX: 95,
            icon: Icons.videocam_rounded,
            label: 'Trực tiếp',
            subtitle: 'Realtime',
            gradientColors: const [Color(0xFF10B981), Color(0xFF34D399)],
            glowColor: const Color(0xFF10B981),
            onTap: _openLiveCamera,
          ),

          // Small decorative bubbles
          ..._buildDecorativeBubbles(),
        ],
      ),
    );
  }

  Widget _buildBackgroundRings() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = 1.0 + (_pulseController.value * 0.03);
        return Transform.scale(
          scale: scale,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer ring
              Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.accentPurple.withValues(alpha: 0.06),
                    width: 1,
                  ),
                ),
              ),
              // Inner ring
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.accentCyan.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFloatingBubble({
    required int index,
    required double size,
    required double offsetY,
    required double offsetX,
    required IconData icon,
    required String label,
    required String subtitle,
    required List<Color> gradientColors,
    required Color glowColor,
    required VoidCallback onTap,
  }) {
    // Staggered entrance animation
    final staggerDelay = index * 0.2;
    final entranceAnim = CurvedAnimation(
      parent: _bubbleController,
      curve: Interval(staggerDelay, (staggerDelay + 0.6).clamp(0.0, 1.0),
          curve: Curves.elasticOut),
    );

    // Each bubble floats at its own phase
    final floatPhase = index * 0.33;

    return AnimatedBuilder(
      animation: Listenable.merge([entranceAnim, _floatController]),
      builder: (context, child) {
        final floatVal =
            math.sin((_floatController.value + floatPhase) * math.pi * 2);
        final floatOffset = floatVal * 6; // 6px float range

        return Transform.translate(
          offset: Offset(
            offsetX * entranceAnim.value,
            (offsetY * entranceAnim.value) + floatOffset,
          ),
          child: Transform.scale(
            scale: entranceAnim.value.clamp(0.0, 1.0),
            child: Opacity(
              opacity: entranceAnim.value.clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: _isModelLoaded ? 1.0 : 0.35,
        child: _BubbleWidget(
          size: size,
          icon: icon,
          label: label,
          subtitle: subtitle,
          gradientColors: gradientColors,
          glowColor: glowColor,
          pulseController: _pulseController,
          onTap: _isModelLoaded ? onTap : () {},
        ),
      ),
    );
  }

  List<Widget> _buildDecorativeBubbles() {
    final decorations = [
      {'x': -140.0, 'y': -40.0, 'size': 18.0, 'color': AppTheme.accentPurple, 'phase': 0.0},
      {'x': 145.0, 'y': -55.0, 'size': 14.0, 'color': AppTheme.accentCyan, 'phase': 0.3},
      {'x': -50.0, 'y': 130.0, 'size': 12.0, 'color': AppTheme.accentGreen, 'phase': 0.6},
      {'x': 60.0, 'y': 140.0, 'size': 16.0, 'color': AppTheme.accentPink, 'phase': 0.8},
      {'x': 155.0, 'y': 25.0, 'size': 10.0, 'color': AppTheme.accentOrange, 'phase': 0.15},
      {'x': -155.0, 'y': 65.0, 'size': 11.0, 'color': AppTheme.accentCyan, 'phase': 0.5},
    ];

    return decorations.map((d) {
      final phase = d['phase'] as double;
      return AnimatedBuilder(
        animation: _floatController,
        builder: (context, child) {
          final floatVal = math.sin((_floatController.value + phase) * math.pi * 2);
          return Transform.translate(
            offset: Offset(
              d['x'] as double,
              (d['y'] as double) + floatVal * 8,
            ),
            child: child,
          );
        },
        child: AnimatedBuilder(
          animation: _bubbleController,
          builder: (context, child) {
            return Opacity(
              opacity: _bubbleController.value.clamp(0.0, 0.6),
              child: child,
            );
          },
          child: Container(
            width: d['size'] as double,
            height: d['size'] as double,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (d['color'] as Color).withValues(alpha: 0.25),
              border: Border.all(
                color: (d['color'] as Color).withValues(alpha: 0.35),
                width: 1,
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  /// ============ CATEGORIES ============
  Widget _buildCategoriesSection() {
    final categories = [
      {'label': 'cardboard', 'vi': 'Bìa carton', 'emoji': '📦'},
      {'label': 'glass', 'vi': 'Thủy tinh', 'emoji': '🥛'},
      {'label': 'metal', 'vi': 'Kim loại', 'emoji': '🥫'},
      {'label': 'paper', 'vi': 'Giấy', 'emoji': '📄'},
      {'label': 'plastic', 'vi': 'Nhựa', 'emoji': '🧴'},
      {'label': 'trash', 'vi': 'Rác thải khác', 'emoji': '🗑️'},
    ];

    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _bubbleController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Nhận diện được 6 loại rác',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: categories.map((cat) {
              final color = AppTheme.getCategoryColor(cat['label']!);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(cat['emoji']!, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(
                      cat['vi']!,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// ============ BUBBLE WIDGET ============
class _BubbleWidget extends StatefulWidget {
  final double size;
  final IconData icon;
  final String label;
  final String subtitle;
  final List<Color> gradientColors;
  final Color glowColor;
  final AnimationController pulseController;
  final VoidCallback onTap;

  const _BubbleWidget({
    required this.size,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.gradientColors,
    required this.glowColor,
    required this.pulseController,
    required this.onTap,
  });

  @override
  State<_BubbleWidget> createState() => _BubbleWidgetState();
}

class _BubbleWidgetState extends State<_BubbleWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;


  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        _pressController.forward();
      },
      onTapUp: (_) {
        _pressController.reverse();
      },
      onTapCancel: () {
        _pressController.reverse();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressController, widget.pulseController]),
        builder: (context, child) {
          final pressScale = 1.0 - (_pressController.value * 0.08);
          final pulseGlow = 0.25 + (widget.pulseController.value * 0.15);

          return Transform.scale(
            scale: pressScale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    widget.gradientColors[1].withValues(alpha: 0.9),
                    widget.gradientColors[0],
                    widget.gradientColors[0].withValues(alpha: 0.85),
                  ],
                  center: const Alignment(-0.3, -0.4),
                  radius: 1.0,
                ),
                boxShadow: [
                  // Main glow
                  BoxShadow(
                    color: widget.glowColor.withValues(alpha: pulseGlow),
                    blurRadius: 25 + (widget.pulseController.value * 8),
                    spreadRadius: 2,
                  ),
                  // Bottom shadow for depth
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                  // Inner highlight (water drop effect)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.12),
                    blurRadius: 1,
                    spreadRadius: -2,
                    offset: const Offset(-3, -3),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Glossy highlight (water drop reflection)
                  Positioned(
                    top: widget.size * 0.12,
                    left: widget.size * 0.22,
                    child: Container(
                      width: widget.size * 0.3,
                      height: widget.size * 0.18,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(
                          Radius.elliptical(
                            widget.size * 0.15,
                            widget.size * 0.09,
                          ),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.35),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Content
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.icon,
                        size: widget.size * 0.28,
                        color: Colors.white,
                      ),
                      SizedBox(height: widget.size * 0.04),
                      Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: widget.size * 0.12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          fontSize: widget.size * 0.09,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
