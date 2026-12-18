import 'package:flutter/material.dart';

/// Design tokens for the Airbnb-inspired Nitikara Editorial visual system.
/// All foreground/background pairs meet WCAG AA contrast (>= 4.5:1 normal, >= 3:1 large).
abstract final class AppColors {
  // Primary Editorial Ink & Coral Accent
  static const Color inkPrimary = Color(0xFF111315); // 18.62:1 on white
  static const Color inkPressed = Color(0xFF2B2F36);
  static const Color coralAccent = Color(0xFFD91B42); // 5.02:1 with white
  static const Color coralSoft = Color(0xFFFDF0F3);

  // Canvas & Surfaces
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color subtleSurface = Color(0xFFF7F7F8);
  static const Color elevatedSurface = Color(0xFFFFFFFF);
  static const Color hairline = Color(0xFFEBECEE);
  static const Color strongBorder = Color(0xFFD4D7DD);

  // Typography (>= 4.5:1 on #FFFFFF)
  static const Color textPrimary = Color(0xFF111315); // 18.62:1
  static const Color textSecondary = Color(0xFF525866); // 7.13:1
  static const Color textMuted = Color(0xFF656B77); // 5.35:1

  // Semantic Tints
  static const Color mintBg = Color(0xFFECF8F3);
  static const Color mintIcon = Color(0xFF0E7C5B); // 4.76:1 on mintBg

  static const Color peachBg = Color(0xFFFEF3EA);
  static const Color peachIcon = Color(0xFFA84B08); // 5.23:1 on peachBg

  static const Color skyBg = Color(0xFFEDF4FC);
  static const Color skyIcon = Color(0xFF1D5B9E); // 6.23:1 on skyBg

  static const Color lavenderBg = Color(0xFFF1F2FB);
  static const Color lavenderIcon = Color(0xFF4353A3);

  static const Color dangerBg = Color(0xFFFDECEC);
  static const Color dangerFg = Color(0xFFC93333);

  static const Color warningBg = Color(0xFFFEF3EA);
  static const Color warningFg = Color(0xFFA84B08);

  static const Color successBg = Color(0xFFECF8F3);
  static const Color successFg = Color(0xFF0E7C5B);

  static const Color starGold = Color(0xFFD49217);

  // Compatibility aliases while screens transition cleanly
  static const Color amberPrimary = coralAccent;
  static const Color amberTint = coralSoft;
}
