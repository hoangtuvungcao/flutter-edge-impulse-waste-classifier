import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Color palette
  static const Color primaryDark = Color(0xFF0D0D1A);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color cardDark = Color(0xFF16213E);
  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentGreen = Color(0xFF10B981);
  static const Color accentOrange = Color(0xFFF59E0B);
  static const Color accentRed = Color(0xFFEF4444);
  static const Color accentPink = Color(0xFFEC4899);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Gradient primaryGradient = LinearGradient(
    colors: [accentPurple, accentCyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient backgroundGradient = LinearGradient(
    colors: [primaryDark, surfaceDark, Color(0xFF0F172A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Colors cho từng loại rác
  static const Map<String, Color> categoryColors = {
    'cardboard': Color(0xFFF59E0B),
    'glass': Color(0xFF06B6D4),
    'metal': Color(0xFF94A3B8),
    'paper': Color(0xFF3B82F6),
    'plastic': Color(0xFFEC4899),
    'trash': Color(0xFFEF4444),
  };

  static Color getCategoryColor(String label) {
    return categoryColors[label] ?? accentPurple;
  }

  // Icons cho từng loại rác
  static const Map<String, IconData> categoryIcons = {
    'cardboard': Icons.inventory_2_outlined,
    'glass': Icons.local_drink_outlined,
    'metal': Icons.hardware_outlined,
    'paper': Icons.description_outlined,
    'plastic': Icons.shopping_bag_outlined,
    'trash': Icons.delete_outline,
  };

  static IconData getCategoryIcon(String label) {
    return categoryIcons[label] ?? Icons.help_outline;
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: primaryDark,
      colorScheme: const ColorScheme.dark(
        primary: accentPurple,
        secondary: accentCyan,
        surface: surfaceDark,
        onPrimary: textPrimary,
        onSecondary: textPrimary,
        onSurface: textPrimary,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
    );
  }
}
