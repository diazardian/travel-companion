import 'package:flutter/material.dart';

/// Design tokens for the Airbnb-inspired Nitikara Editorial visual system.
/// Both Light and Dark palettes meet WCAG AA contrast (>= 4.5:1 normal, >= 3:1 large).
abstract final class AppColors {
  // Primary Editorial Ink & Coral Accent (Light)
  static const Color inkPrimary = Color(0xFF111315); // 18.62:1 on white
  static const Color inkPressed = Color(0xFF2B2F36);
  static const Color coralAccent = Color(0xFFD91B42); // 5.02:1 with white
  static const Color coralSoft = Color(0xFFFDF0F3);
  static const Color flightOrange = Color(0xFFEA580C); // SkyLane warm accent
  static const Color flightOrangeSoft = Color(0xFFFFF3EB);

  // Canvas & Surfaces (Light)
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color subtleSurface = Color(0xFFF7F7F8);
  static const Color elevatedSurface = Color(0xFFFFFFFF);
  static const Color hairline = Color(0xFFEBECEE);
  static const Color strongBorder = Color(0xFFD4D7DD);

  // Typography (Light, >= 4.5:1 on #FFFFFF)
  static const Color textPrimary = Color(0xFF111315);
  static const Color textSecondary = Color(0xFF525866);
  static const Color textMuted = Color(0xFF656B77);

  // Dark Mode Palette
  static const Color darkCanvas = Color(0xFF0D0F12);
  static const Color darkSubtle = Color(0xFF16191F);
  static const Color darkElevated = Color(0xFF1E222A);
  static const Color darkHairline = Color(0xFF2A2F3A);
  static const Color darkStrongBorder = Color(0xFF3E4554);
  static const Color darkTextPrimary = Color(0xFFF6F7F9);
  static const Color darkTextSecondary = Color(0xFFA8B0BE);
  static const Color darkTextMuted = Color(0xFF8A93A2);
  static const Color darkCoral = Color(0xFFFF4D6D);
  static const Color darkCoralSoft = Color(0xFF31141C);

  // Semantic Tints (Light)
  static const Color mintBg = Color(0xFFECF8F3);
  static const Color mintIcon = Color(0xFF0E7C5B);
  static const Color darkMintBg = Color(0xFF102A22);
  static const Color darkMintIcon = Color(0xFF34D399);

  static const Color peachBg = Color(0xFFFEF3EA);
  static const Color peachIcon = Color(0xFFA84B08);
  static const Color darkPeachBg = Color(0xFF2E1E12);
  static const Color darkPeachIcon = Color(0xFFFB923C);

  static const Color skyBg = Color(0xFFEDF4FC);
  static const Color skyIcon = Color(0xFF1D5B9E);
  static const Color darkSkyBg = Color(0xFF112338);
  static const Color darkSkyIcon = Color(0xFF60A5FA);

  static const Color lavenderBg = Color(0xFFF1F2FB);
  static const Color lavenderIcon = Color(0xFF4353A3);

  static const Color dangerBg = Color(0xFFFDECEC);
  static const Color dangerFg = Color(0xFFC93333);
  static const Color darkDangerBg = Color(0xFF321619);
  static const Color darkDangerFg = Color(0xFFF87171);

  static const Color warningBg = Color(0xFFFEF3EA);
  static const Color warningFg = Color(0xFFA84B08);

  static const Color successBg = Color(0xFFECF8F3);
  static const Color successFg = Color(0xFF0E7C5B);

  static const Color starGold = Color(0xFFD49217);

  // Compatibility aliases
  static const Color amberPrimary = coralAccent;
  static const Color amberTint = coralSoft;
}

@immutable
class NitikaraPalette extends ThemeExtension<NitikaraPalette> {
  const NitikaraPalette({
    required this.canvas,
    required this.subtle,
    required this.elevated,
    required this.hairline,
    required this.strongBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ink,
    required this.onInk,
    required this.coral,
    required this.coralSoft,
    required this.mintBg,
    required this.mintFg,
    required this.peachBg,
    required this.peachFg,
    required this.skyBg,
    required this.skyFg,
    required this.dangerBg,
    required this.dangerFg,
    required this.isDark,
  });

  final Color canvas;
  final Color subtle;
  final Color elevated;
  final Color hairline;
  final Color strongBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color ink;
  final Color onInk;
  final Color coral;
  final Color coralSoft;
  final Color mintBg;
  final Color mintFg;
  final Color peachBg;
  final Color peachFg;
  final Color skyBg;
  final Color skyFg;
  final Color dangerBg;
  final Color dangerFg;
  final bool isDark;

  static const light = NitikaraPalette(
    canvas: AppColors.canvas,
    subtle: AppColors.subtleSurface,
    elevated: AppColors.elevatedSurface,
    hairline: AppColors.hairline,
    strongBorder: AppColors.strongBorder,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    ink: AppColors.inkPrimary,
    onInk: Colors.white,
    coral: AppColors.coralAccent,
    coralSoft: AppColors.coralSoft,
    mintBg: AppColors.mintBg,
    mintFg: AppColors.mintIcon,
    peachBg: AppColors.peachBg,
    peachFg: AppColors.peachIcon,
    skyBg: AppColors.skyBg,
    skyFg: AppColors.skyIcon,
    dangerBg: AppColors.dangerBg,
    dangerFg: AppColors.dangerFg,
    isDark: false,
  );

  static const dark = NitikaraPalette(
    canvas: AppColors.darkCanvas,
    subtle: AppColors.darkSubtle,
    elevated: AppColors.darkElevated,
    hairline: AppColors.darkHairline,
    strongBorder: AppColors.darkStrongBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    ink: Color(0xFFF6F7F9),
    onInk: AppColors.darkCanvas,
    coral: AppColors.darkCoral,
    coralSoft: AppColors.darkCoralSoft,
    mintBg: AppColors.darkMintBg,
    mintFg: AppColors.darkMintIcon,
    peachBg: AppColors.darkPeachBg,
    peachFg: AppColors.darkPeachIcon,
    skyBg: AppColors.darkSkyBg,
    skyFg: AppColors.darkSkyIcon,
    dangerBg: AppColors.darkDangerBg,
    dangerFg: AppColors.darkDangerFg,
    isDark: true,
  );

  @override
  NitikaraPalette copyWith({
    Color? canvas,
    Color? subtle,
    Color? elevated,
    Color? hairline,
    Color? strongBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? ink,
    Color? onInk,
    Color? coral,
    Color? coralSoft,
    Color? mintBg,
    Color? mintFg,
    Color? peachBg,
    Color? peachFg,
    Color? skyBg,
    Color? skyFg,
    Color? dangerBg,
    Color? dangerFg,
    bool? isDark,
  }) {
    return NitikaraPalette(
      canvas: canvas ?? this.canvas,
      subtle: subtle ?? this.subtle,
      elevated: elevated ?? this.elevated,
      hairline: hairline ?? this.hairline,
      strongBorder: strongBorder ?? this.strongBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      coral: coral ?? this.coral,
      coralSoft: coralSoft ?? this.coralSoft,
      mintBg: mintBg ?? this.mintBg,
      mintFg: mintFg ?? this.mintFg,
      peachBg: peachBg ?? this.peachBg,
      peachFg: peachFg ?? this.peachFg,
      skyBg: skyBg ?? this.skyBg,
      skyFg: skyFg ?? this.skyFg,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerFg: dangerFg ?? this.dangerFg,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  NitikaraPalette lerp(ThemeExtension<NitikaraPalette>? other, double t) {
    if (other is! NitikaraPalette) return this;
    return NitikaraPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      strongBorder: Color.lerp(strongBorder, other.strongBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t)!,
      mintBg: Color.lerp(mintBg, other.mintBg, t)!,
      mintFg: Color.lerp(mintFg, other.mintFg, t)!,
      peachBg: Color.lerp(peachBg, other.peachBg, t)!,
      peachFg: Color.lerp(peachFg, other.peachFg, t)!,
      skyBg: Color.lerp(skyBg, other.skyBg, t)!,
      skyFg: Color.lerp(skyFg, other.skyFg, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension NitikaraThemeContext on BuildContext {
  NitikaraPalette get palette =>
      Theme.of(this).extension<NitikaraPalette>() ?? NitikaraPalette.light;
}
