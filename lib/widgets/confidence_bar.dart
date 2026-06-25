import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated bar hiển thị confidence cho từng label
class ConfidenceBar extends StatelessWidget {
  final String label;
  final String labelVi;
  final String emoji;
  final double confidence;
  final bool isTop;
  final Duration animationDuration;

  const ConfidenceBar({
    super.key,
    required this.label,
    required this.labelVi,
    required this.emoji,
    required this.confidence,
    this.isTop = false,
    this.animationDuration = const Duration(milliseconds: 800),
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getCategoryColor(label);
    final percentage = (confidence * 100).toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  labelVi,
                  style: TextStyle(
                    fontSize: isTop ? 16 : 14,
                    fontWeight: isTop ? FontWeight.w700 : FontWeight.w500,
                    color: isTop ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  '$percentage%',
                  key: ValueKey(percentage),
                  style: TextStyle(
                    fontSize: isTop ? 18 : 14,
                    fontWeight: FontWeight.w800,
                    color: isTop ? color : AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                // Background bar
                Container(
                  height: isTop ? 12 : 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                // Animated fill bar
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: confidence),
                  duration: animationDuration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      widthFactor: value.clamp(0.0, 1.0),
                      child: Container(
                        height: isTop ? 12 : 8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color,
                              color.withValues(alpha: 0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: isTop
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
