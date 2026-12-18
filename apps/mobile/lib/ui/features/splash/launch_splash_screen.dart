import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../core/app_state.dart';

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
    final isLoggedIn = widget.appState.isAuthenticated;
    final bgColor = isLoggedIn ? AppColors.canvas : AppColors.inkPrimary;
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
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: isLoggedIn
                      ? _LoggedInSplashCard(
                          firstName: firstName,
                          city: city,
                          pairLabel:
                              '${widget.appState.liveRate.base} -> ${widget.appState.profile.homeCurrency}',
                          progressAnimation: _fade,
                        )
                      : _LoggedOutSplashBrand(progressAnimation: _fade),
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
  const _LoggedOutSplashBrand({required this.progressAnimation});

  final Animation<double> progressAnimation;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.coralAccent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.explore_outlined,
            size: 34,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Nitikara',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: Colors.white,
                fontSize: 30,
                letterSpacing: -0.6,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Teman jalan hemat, rute kereta lokal & etika wilayah',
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
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.coralAccent),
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
    required this.firstName,
    required this.city,
    required this.pairLabel,
    required this.progressAnimation,
  });

  final String firstName;
  final String city;
  final String pairLabel;
  final Animation<double> progressAnimation;

  @override
  Widget build(BuildContext context) {
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'N';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.coralAccent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.explore_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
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
            color: AppColors.subtleSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.inkPrimary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Selamat datang kembali, $firstName',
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
                  _StatusChip(icon: Icons.currency_exchange_rounded, label: pairLabel),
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
                      backgroundColor: AppColors.hairline,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.inkPrimary,
                      ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.coralAccent),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
