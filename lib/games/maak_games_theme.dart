import 'package:flutter/material.dart';

/// Calm, eye-friendly design system for "معاك (Ma'ak)" educational games.
/// Follows the requested RTL Arabic accessibility palette without distracting flashing.
class MaakGamesTheme {
  // Core requested palette
  static const Color primary = Color(0xFF0E4D64);
  static const Color primarySoft = Color(0xFF1A6A86);
  static const Color secondary = Color(0xFFE0F2F1);
  static const Color accent = Color(0xFFF5EFE6);
  static const Color background = Color(0xFFFFFFFF);

  // Calm supporting tones
  static const Color textPrimary = Color(0xFF10323F);
  static const Color textSecondary = Color(0xFF4F6B75);
  static const Color border = Color(0xFFCFE3E2);
  static const Color success = Color(0xFF2E7D6B);
  static const Color successBg = Color(0xFFE3F4EE);
  static const Color warning = Color(0xFFD99528);
  static const Color warningBg = Color(0xFFFDF3E1);
  static const Color gentleError = Color(0xFFC95A5A);
  static const Color gentleErrorBg = Color(0xFFFBEBEB);
  static const Color starGold = Color(0xFFE8B030);

  // Section card tints (muted, calm pastels harmonized with #0E4D64 / #E0F2F1 / #F5EFE6)
  static const Color autismBg = Color(0xFFE3F1F4);
  static const Color autismAccent = Color(0xFF0E4D64);

  static const Color downBg = Color(0xFFF5EFE6);
  static const Color downAccent = Color(0xFF8E6334);

  static const Color intellectualBg = Color(0xFFE0F2F1);
  static const Color intellectualAccent = Color(0xFF1D6B63);

  static const String fontFamily = 'Cairo';

  static TextStyle heading({double size = 24, Color color = textPrimary}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.3,
      );

  static TextStyle body({double size = 16, Color color = textSecondary}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.45,
      );

  static BoxDecoration calmCard({
    Color color = background,
    Color borderColor = border,
    double radius = 24,
  }) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: primary.withAlpha(12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
}
