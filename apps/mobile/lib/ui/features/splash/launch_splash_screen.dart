import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';

class LaunchSplashScreen extends StatefulWidget {
  const LaunchSplashScreen({
    super.key,
    required this.appState,
    this.duration = const Duration(milliseconds: 520),
  });

  final NitikaraAppState appState;
  final Duration duration;

  @override
  State<LaunchSplashScreen> createState() => _LaunchSplashScreenState();
}

class _LaunchSplashScreenState extends State<LaunchSplashScreen>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  late Animation<double> _fade;
  late Animation<double> _scale;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    if (widget.duration == Duration.zero) {
      _fade = const AlwaysStoppedAnimation(1.0);
      _scale = const AlwaysStoppedAnimation(1.0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _finishSplash());
      return;
    }

    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller = controller;
    _fade = CurvedAnimation(parent: controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
    );
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });
    controller.forward();
  }

  void _finishSplash() {
    if (!mounted || _completed) return;
    _completed = true;
    widget.appState.markLaunchSplashDone();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Traveler';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isLoggedIn = widget.appState.isAuthenticated;
    final bgColor = isLoggedIn ? p.canvas : AppColors.inkPrimary;
    final city = widget.appState.rulesCheck.detectedCity;
    final firstName = _firstName(widget.appState.profile.fullName);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: isLoggedIn
                      ? _LoggedInSplashCard(
                          greeting: l10n.welcomeBack(firstName),
                          firstName: firstName,
                          city: city,
                          pairLabel:
                              '${widget.appState.liveRate.base} -> ${widget.appState.profile.homeCurrency}',
                          progressAnimation: _fade,
                        )
                      : _LoggedOutSplashBrand(
                          tagline: l10n.appTagline,
                          progressAnimation: _fade,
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

class _LoggedOutSplashBrand extends StatelessWidget {
  const _LoggedOutSplashBrand({
    required this.tagline,
    required this.progressAnimation,
  });

  final String tagline;
  final Animation<double> progressAnimation;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NitikaraLogoMark(size: 84, borderRadius: 24),
        const SizedBox(height: 20),
        Text(
          'Nitikara',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: Colors.white,
                fontSize: 32,
                letterSpacing: -0.6,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          tagline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: 120,
          child: AnimatedBuilder(
            animation: progressAnimation,
            builder: (context, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progressAnimation.value,
                  minHeight: 3,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.coralAccent,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LoggedInSplashCard extends StatelessWidget {
  const _LoggedInSplashCard({
    required this.greeting,
    required this.firstName,
    required this.city,
    required this.pairLabel,
    required this.progressAnimation,
  });

  final String greeting;
  final String firstName;
  final String city;
  final String pairLabel;
  final Animation<double> progressAnimation;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'N';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NitikaraLogoMark(size: 40, borderRadius: 12),
            const SizedBox(width: 10),
            Text(
              'Nitikara',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
        const SizedBox(height: 28),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: p.subtle,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.hairline),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: p.ink,
                child: Text(
                  initial,
                  style: TextStyle(
                    color: p.onInk,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                greeting,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _StatusChip(icon: Icons.location_on_outlined, label: city),
                  _StatusChip(
                    icon: Icons.currency_exchange_rounded,
                    label: pairLabel,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              AnimatedBuilder(
                animation: progressAnimation,
                builder: (context, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progressAnimation.value,
                      minHeight: 3,
                      backgroundColor: p.hairline,
                      valueColor: AlwaysStoppedAnimation<Color>(p.coral),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.coral),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: p.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
