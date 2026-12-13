import 'package:flutter/material.dart';

class AppTheme {
  // Brand colors
  static const Color primary = Color(0xFF394965);     // Scandinavian Navy (Primary)
  static const Color accent = Color(0xFFE17055);      // Coral Accent
  static const Color accentTeal = Color(0xFF00ACC1);  // Vendor/Manager Teal
  static const Color brandGreen = Color(0xFF2CA363);  // Zameen-style Brand Green
  
  // Backgrounds & Neutrals
  static const Color bg = Color(0xFFFAFBFF);          // Soft Muted Background
  static const Color cardBg = Colors.white;
  static const Color divider = Color(0xFFE5EFF5);
  static const Color textHead = Color(0xFF212E43);
  static const Color textMuted = Color(0xFF7A8899);
  
  // States
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFF15A4A);

  // Helper method for custom shadows
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: textHead.withOpacity(0.04),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
}
