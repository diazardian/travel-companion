import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/motion_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToAuth() async {
    await widget.appState.completeIntro();
    if (mounted) {
      context.go('/auth');
    }
  }

  Future<void> _nextOrFinish() async {
    if (_pageIndex < 2) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      await _goToAuth();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final slides = [
      (
        city: 'Kyoto',
        heroCaption: 'Kyoto, Japan · Stay & Local Etiquette',
        title: '${l10n.onboardingTitlePrefix}${l10n.appName}',
        subtitle: l10n.onboardingSubtitle,
      ),
      (
        city: 'Tokyo',
        heroCaption: 'Tokyo, Japan · Unwritten Rules Alert',
        title: 'Larangan Tidak Tertulis Muncul Otomatis',
        subtitle:
            'Saat terdeteksi di luar daerah asalmu, Nitikara memunculkan pantangan lokal terkurasi beserta sumber resmi yang siap offline.',
      ),
      (
        city: 'Singapore',
        heroCaption: 'Singapore · Transit Decoder & Live Kurs',
        title: 'Paham Rute Kereta Rumit, Kurs & Budget',
        subtitle:
            'Panduan peron JR Train dan Metro langkah demi langkah, konversi kurs langsung, serta saran hemat AI berbasis posisi homestay.',
      ),
    ];
    final activeSlide = slides[_pageIndex];

    return Scaffold(
      backgroundColor: AppColors.inkPrimary,
      body: Column(
        children: [
          // Top Parallax Photographic Showcase
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (idx) => setState(() => _pageIndex = idx),
                  itemBuilder: (context, index) {
                    return AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, child) {
                        var delta = 0.0;
                        if (_pageController.hasClients &&
                            _pageController.position.haveDimensions) {
                          delta = (_pageController.page ?? _pageIndex.toDouble()) -
                              index;
                        }
                        return Transform.translate(
                          offset: Offset(delta * 26, 0),
                          child: child,
                        );
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          EditorialPhoto(
                            imageUrl: EditorialDestinations.photoForCity(
                              slides[index].city,
                            ),
                            fallbackLabel: slides[index].city,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.35),
                                  Colors.black.withValues(alpha: 0.12),
                                  Colors.black.withValues(alpha: 0.72),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 22,
                            right: 22,
                            bottom: 22,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    slides[index].heroCaption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Top floating navigation bar
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.48),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.explore_outlined,
                                  size: 16,
                                  color: AppColors.coralAccent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.appName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            height: 44,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor:
                                    Colors.black.withValues(alpha: 0.45),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: _goToAuth,
                              child: const Text('Lewati'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Lower Editorial Content Sheet
          Expanded(
            flex: 4,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Column(
                              key: ValueKey(_pageIndex),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeSlide.title,
                                  style:
                                      Theme.of(context).textTheme.displaySmall,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  activeSlide.subtitle,
                                  style:
                                      Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Row(
                            children: List.generate(3, (idx) {
                              final active = _pageIndex == idx;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.only(right: 6),
                                width: active ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.coralAccent
                                      : AppColors.hairline,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            }),
                          ),
                          const Spacer(),
                          Text(
                            '${_pageIndex + 1} / 3',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _nextOrFinish,
                        child: Text(
                          _pageIndex < 2
                              ? 'Lanjut'
                              : 'Masuk atau Daftar Akun',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
