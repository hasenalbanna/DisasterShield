import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class _OnboardingSlide {
  final String badge;
  final String title;
  final String description;
  final String imageAsset;
  final IconData icon;
  final Color accent;

  const _OnboardingSlide({
    required this.badge,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.icon,
    required this.accent,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final path in const [
      'assets/images/onboarding_radar.jpg',
      'assets/images/hero_1.jpg',
      'assets/images/hero_2.jpg',
      'assets/images/hero_3.jpg',
      'assets/images/hero_4.jpg',
    ]) {
      precacheImage(AssetImage(path), context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishGuide() async {
    HapticFeedback.lightImpact();
    if (widget.isReplay) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishGuide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final slides = [
      _OnboardingSlide(
        badge: '01 • MONITOR',
        title: 'Live Disaster Radar',
        description:
            'Track floods, downed power lines, and blocked roads in real time within a 1 to 10 km perimeter.',
        imageAsset: 'assets/images/onboarding_radar.jpg',
        icon: Icons.radar_rounded,
        accent: c.radarColor,
      ),
      _OnboardingSlide(
        badge: '02 • REPORT',
        title: 'Emergency Reporting',
        description:
            'Capture compressed photo evidence with an exact GPS map pin to warn nearby citizens fast.',
        imageAsset: 'assets/images/hero_4.jpg',
        icon: Icons.photo_camera_rounded,
        accent: c.reportColor,
      ),
      _OnboardingSlide(
        badge: '03 • SOS',
        title: 'SOS Assistance',
        description:
            'Hold the SOS button for 3 seconds to broadcast your location with acoustic siren and strobe.',
        imageAsset: 'assets/images/hero_3.jpg',
        icon: Icons.emergency_rounded,
        accent: c.sosColor,
      ),
      _OnboardingSlide(
        badge: '04 • VOICE AI',
        title: 'Falcon AI Hands-Free',
        description:
            'Say "Hey Falcon" when your hands are trapped to classify danger and dispatch help by voice.',
        imageAsset: 'assets/images/hero_1.jpg',
        icon: Icons.mic_rounded,
        accent: c.falconColor,
      ),
      _OnboardingSlide(
        badge: '05 • SURVIVAL',
        title: 'Safe Zones & Routes',
        description:
            'Access evacuation routes, nearby shelters, flood depth gauges, and offline emergency guides.',
        imageAsset: 'assets/images/hero_2.jpg',
        icon: Icons.verified_user_rounded,
        accent: c.safetyColor,
      ),
    ];

    final activeSlide = slides[_currentPage];

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Top Header + Skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: c.navy,
                              borderRadius: BorderRadius.circular(AppRadii.iconBox),
                            ),
                            child: const Icon(
                              Icons.shield_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('DisasterShield', style: AppTypography.cardTitle(c.textPrimary)),
                        ],
                      ),
                      Semantics(
                        button: true,
                        label: widget.isReplay ? 'Close Guide' : 'Skip Onboarding',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: AppSpacing.minTouchTarget,
                            minHeight: AppSpacing.minTouchTarget,
                          ),
                          child: TextButton(
                            onPressed: _finishGuide,
                            child: Text(
                              widget.isReplay ? 'Close' : 'Skip',
                              style: AppTypography.bodySmall(c.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Slides
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: slides.length,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemBuilder: (context, index) => _SlideView(slide: slides[index]),
                  ),
                ),

                // Animated Dot Indicator + Full-width Next / Get Started (height 52)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.sm,
                    AppSpacing.screenPadding,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(slides.length, (idx) {
                          final active = idx == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                            height: 8,
                            width: active ? 24 : 8,
                            decoration: BoxDecoration(
                              color: active ? activeSlide.accent : c.border,
                              borderRadius: BorderRadius.circular(AppRadii.chip),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        button: true,
                        label: _currentPage == slides.length - 1
                            ? 'Get Started'
                            : 'Next slide',
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: activeSlide.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadii.tile),
                              ),
                            ),
                            onPressed: _nextPage,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _currentPage == slides.length - 1
                                      ? (widget.isReplay ? 'Done' : 'Get Started')
                                      : 'Next',
                                  style: AppTypography.cardTitle(Colors.white),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Icon(
                                  _currentPage == slides.length - 1
                                      ? Icons.check_circle_rounded
                                      : Icons.arrow_forward_rounded,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _OnboardingSlide slide;

  const _SlideView({required this.slide});

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = (constraints.maxHeight * 0.56).clamp(180.0, 320.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: imageHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.hero),
                  border: Border.all(color: c.border),
                  color: c.navy,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.hero - 1),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        slide.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [c.navy, slide.accent.withValues(alpha: 0.7)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Center(
                            child: Icon(slide.icon, size: 64, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.md,
                        left: AppSpacing.md,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: c.navy.withValues(alpha: 0.84),
                            borderRadius: BorderRadius.circular(AppRadii.chip),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(slide.icon, size: 14, color: Colors.white),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                slide.badge,
                                style: AppTypography.caption(Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(slide.title, style: AppTypography.title(c.textPrimary)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                slide.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(c.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
