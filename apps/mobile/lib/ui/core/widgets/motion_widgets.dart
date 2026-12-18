import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Subtle slide + fade entrance respecting reduced-motion preferences.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 260),
    this.slideOffset = 14,
  });

  final Widget child;
  final int index;
  final Duration duration;
  final double slideOffset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final cappedIndex = index.clamp(0, 6);
    final delayFraction = cappedIndex * 0.08;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(
        milliseconds: duration.inMilliseconds + (cappedIndex * 45),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, t, builtChild) {
        final adjusted = delayFraction >= 0.9
            ? t
            : ((t - delayFraction) / (1 - delayFraction)).clamp(0.0, 1.0);
        return Opacity(
          opacity: adjusted,
          child: Transform.translate(
            offset: Offset(0, (1 - adjusted) * slideOffset),
            child: builtChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Tactile press-down micro-interaction for editorial cards.
class PressScaleCard extends StatefulWidget {
  const PressScaleCard({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 18,
  });

  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;

  @override
  State<PressScaleCard> createState() => _PressScaleCardState();
}

class _PressScaleCardState extends State<PressScaleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Heart favorite button with 44x44 accessible tap target and coral bounce.
class BouncyFavoriteButton extends StatefulWidget {
  const BouncyFavoriteButton({
    super.key,
    required this.isSaved,
    required this.onTap,
    this.tooltip = 'Simpan penginapan',
  });

  final bool isSaved;
  final VoidCallback onTap;
  final String tooltip;

  @override
  State<BouncyFavoriteButton> createState() => _BouncyFavoriteButtonState();
}

class _BouncyFavoriteButtonState extends State<BouncyFavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.24), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.24, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  }

  @override
  void didUpdateWidget(covariant BouncyFavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSaved != widget.isSaved) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Material(
          color: Colors.white.withValues(alpha: 0.94),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onTap,
            child: Semantics(
              button: true,
              label: widget.tooltip,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: ScaleTransition(
                  scale: MediaQuery.disableAnimationsOf(context)
                      ? const AlwaysStoppedAnimation(1.0)
                      : _scale,
                  child: Icon(
                    widget.isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 18,
                    color: widget.isSaved
                        ? AppColors.coralAccent
                        : AppColors.inkPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Editorial shimmer placeholder block for loading states.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.borderRadius = 16,
  });

  final double height;
  final double width;
  final double borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: p.subtle,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          p.isDark ? const Color(0xFF1D2129) : const Color(0xFFF2F3F5),
          p.isDark ? const Color(0xFF282E3A) : const Color(0xFFE6E8EC),
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Curated atmospheric travel photography mapped to supported regions with
/// deterministic gradient/icon fallbacks when offline.
abstract final class EditorialDestinations {
  static const Map<String, String> heroPhotoByCity = {
    'Kyoto':
        'https://images.unsplash.com/photo-1493976040374-85c8e12f0c0e?auto=format&fit=crop&w=1200&q=80',
    'Tokyo':
        'https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?auto=format&fit=crop&w=1200&q=80',
    'Osaka':
        'https://images.unsplash.com/photo-1590559899731-a382839e5549?auto=format&fit=crop&w=1200&q=80',
    'Singapore':
        'https://images.unsplash.com/photo-1525625293386-3f8f99389edd?auto=format&fit=crop&w=1200&q=80',
    'Bangkok':
        'https://images.unsplash.com/photo-1508009603885-50cf7c579365?auto=format&fit=crop&w=1200&q=80',
    'Jakarta':
        'https://images.unsplash.com/photo-1555899434-94d1368aa7af?auto=format&fit=crop&w=1200&q=80',
    'Bali':
        'https://images.unsplash.com/photo-1537996194471-e657df975ab4?auto=format&fit=crop&w=1200&q=80',
  };

  static String photoForCity(String city) {
    final normalized = city.toLowerCase();
    for (final entry in heroPhotoByCity.entries) {
      if (normalized.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }
    return heroPhotoByCity['Kyoto']!;
  }
}

/// Network editorial photograph with offline/error gradient fallback so imagery
/// always stays refined offline and in widget tests.
class EditorialPhoto extends StatelessWidget {
  const EditorialPhoto({
    super.key,
    required this.imageUrl,
    required this.fallbackLabel,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final String fallbackLabel;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  static List<Color> _paletteFor(String label) {
    final key = label.toLowerCase();
    if (key.contains('kyoto')) {
      return const [Color(0xFF4A1D2B), Color(0xFF1A1D24)];
    }
    if (key.contains('tokyo')) {
      return const [Color(0xFF1A2540), Color(0xFF111315)];
    }
    if (key.contains('osaka')) {
      return const [Color(0xFF472C1E), Color(0xFF191A1F)];
    }
    if (key.contains('singapore')) {
      return const [Color(0xFF11393B), Color(0xFF111315)];
    }
    if (key.contains('bangkok')) {
      return const [Color(0xFF4D3414), Color(0xFF1C1917)];
    }
    return const [Color(0xFF233042), Color(0xFF111315)];
  }

  @override
  Widget build(BuildContext context) {
    Widget fallback() {
      final colors = _paletteFor(fallbackLabel);
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.landscape_outlined,
            size: (height != null && height! < 110) ? 26 : 42,
            color: Colors.white.withValues(alpha: 0.24),
          ),
        ),
      );
    }

    final img = SizedBox(
      width: width,
      height: height,
      child: Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return fallback();
        },
        errorBuilder: (context, error, stackTrace) => fallback(),
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: img);
    }
    return img;
  }
}
