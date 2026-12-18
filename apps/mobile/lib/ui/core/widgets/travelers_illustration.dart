import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Flat editorial illustration matching the warm traveler silhouettes from the
/// visual reference center screen (terracotta, sage, mustard, and slate).
class TravelersIllustration extends StatelessWidget {
  const TravelersIllustration({super.key, this.height = 240});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TravelersPainter(),
      ),
    );
  }
}

class _TravelersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final baselineY = size.height * 0.92;

    // Ground soft shadow strip
    final groundPaint = Paint()..color = AppColors.subtleSurface;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(centerX, baselineY + 4), width: 270, height: 14),
        const Radius.circular(8),
      ),
      groundPaint,
    );

    // Left suitcase (terracotta)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - 122, baselineY - 66, 32, 62),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFD86C34),
    );

    // Right suitcase (amber mustard)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX + 86, baselineY - 60, 30, 56),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.amberPrimary,
    );

    // 4 stylized traveler figures
    _drawTraveler(
      canvas,
      x: centerX - 78,
      baseY: baselineY,
      coatColor: const Color(0xFF4B5E53), // sage green coat
      pantsColor: const Color(0xFF282E35),
      skinColor: const Color(0xFFE1B18E),
      hatColor: const Color(0xFF1E242B),
      heightScale: 1.0,
    );
    _drawTraveler(
      canvas,
      x: centerX - 28,
      baseY: baselineY,
      coatColor: const Color(0xFF839B7E), // soft sage
      pantsColor: const Color(0xFF455563),
      skinColor: const Color(0xFFF6CBB0),
      hatColor: const Color(0xFFE5912C),
      heightScale: 0.93,
    );
    _drawTraveler(
      canvas,
      x: centerX + 22,
      baseY: baselineY,
      coatColor: const Color(0xFFD45B2A), // terracotta knit
      pantsColor: const Color(0xFFA94A2A),
      skinColor: const Color(0xFFC48259),
      hatColor: const Color(0xFF5D3A26),
      heightScale: 0.97,
    );
    _drawTraveler(
      canvas,
      x: centerX + 70,
      baseY: baselineY,
      coatColor: const Color(0xFF2D3942), // dark slate jacket
      pantsColor: const Color(0xFF4F6268),
      skinColor: const Color(0xFFDF9E72),
      hatColor: const Color(0xFFE9A83B),
      heightScale: 1.02,
    );
  }

  void _drawTraveler(
    Canvas canvas, {
    required double x,
    required double baseY,
    required Color coatColor,
    required Color pantsColor,
    required Color skinColor,
    required Color hatColor,
    required double heightScale,
  }) {
    final torsoH = 68 * heightScale;
    final legH = 64 * heightScale;

    // Legs
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 12, baseY - legH, 10, legH),
        const Radius.circular(4),
      ),
      Paint()..color = pantsColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 2, baseY - legH, 10, legH),
        const Radius.circular(4),
      ),
      Paint()..color = pantsColor,
    );

    // Coat / torso
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 18, baseY - legH - torsoH + 8, 36, torsoH),
        const Radius.circular(12),
      ),
      Paint()..color = coatColor,
    );

    // Head
    final headCenter = Offset(x, baseY - legH - torsoH - 8);
    canvas.drawCircle(headCenter, 13, Paint()..color = skinColor);

    // Hat / Hair cap
    canvas.drawArc(
      Rect.fromCircle(center: headCenter.translate(0, -2), radius: 14),
      3.14,
      3.14,
      true,
      Paint()..color = hatColor,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
