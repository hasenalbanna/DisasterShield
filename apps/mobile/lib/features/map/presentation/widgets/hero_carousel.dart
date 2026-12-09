import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/models/user_profile_model.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../onboarding/presentation/screens/onboarding_screen.dart';
import '../../../voice_sos/presentation/widgets/falcon_voice_modal.dart';

class _HeroSlide {
  final String imageAsset;
  final String subtext;
  final Color accent;

  const _HeroSlide({
    required this.imageAsset,
    required this.subtext,
    required this.accent,
  });
}

class HeroCarousel extends StatefulWidget {
  final VoidCallback onOpenReport;
  final VoidCallback onOpenSos;

  const HeroCarousel({
    super.key,
    required this.onOpenReport,
    required this.onOpenSos,
  });

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  AnimationController? _waterfallController;
  Timer? _autoTimer;
  int _currentPage = 0;
  bool _isPausedByTouch = false;

  AnimationController _getWaterfallController() {
    return _waterfallController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  static const List<_HeroSlide> _slides = [
    _HeroSlide(
      imageAsset: 'assets/images/hero_1.jpg',
      subtext: 'Flood alert radar & real-time perimeter monitoring.',
      accent: Color(0xFF0284C7),
    ),
    _HeroSlide(
      imageAsset: 'assets/images/hero_2.jpg',
      subtext: 'Verified safe evacuation routes & nearby shelters.',
      accent: Color(0xFF059669),
    ),
    _HeroSlide(
      imageAsset: 'assets/images/hero_3.jpg',
      subtext: 'Instant SOS dispatch, acoustic siren & strobe beacon.',
      accent: Color(0xFFDC2626),
    ),
    _HeroSlide(
      imageAsset: 'assets/images/hero_4.jpg',
      subtext: 'Community hazard reporting with GPS & photo proof.',
      accent: Color(0xFF7C3AED),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _getWaterfallController();
    _startAutoAdvance();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final slide in _slides) {
      precacheImage(AssetImage(slide.imageAsset), context);
    }
  }

  void _startAutoAdvance() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _isPausedByTouch || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % _slides.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _waterfallController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return ValueListenableBuilder<UserProfileModel?>(
      valueListenable: AuthService.activeProfileNotifier,
      builder: (context, profile, _) {
        final firstName = (profile?.displayName.isNotEmpty == true)
            ? profile!.displayName.split(' ').first
            : 'MRA';

        return Listener(
          onPointerDown: (_) => _isPausedByTouch = true,
          onPointerUp: (_) => _isPausedByTouch = false,
          onPointerCancel: (_) => _isPausedByTouch = false,
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadii.hero),
              ),
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return _HeroSlideItem(
                        slide: slide,
                        firstName: firstName,
                        navy: c.navy,
                        waterfallAnimation: _getWaterfallController(),
                        onHeyFalcon: () {
                          HapticFeedback.lightImpact();
                          FalconVoiceModal.show(context);
                        },
                        onReport: () {
                          HapticFeedback.lightImpact();
                          widget.onOpenReport();
                        },
                        onSos: () {
                          HapticFeedback.mediumImpact();
                          widget.onOpenSos();
                        },
                      );
                    },
                  ),

                  // Top-right "Guide" pill
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.md,
                    child: Semantics(
                      button: true,
                      label: 'Open App Guide',
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const OnboardingScreen(isReplay: true),
                              ),
                            );
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.menu_book_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text('Guide', style: AppTypography.caption(Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom-center pill dot indicator
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: AppSpacing.xs,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (idx) {
                        final active = idx == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: active
                                ? c.weatherColor
                                : c.textSecondary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(AppRadii.chip),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroSlideItem extends StatelessWidget {
  final _HeroSlide slide;
  final String firstName;
  final Color navy;
  final Animation<double> waterfallAnimation;
  final VoidCallback onHeyFalcon;
  final VoidCallback onReport;
  final VoidCallback onSos;

  const _HeroSlideItem({
    required this.slide,
    required this.firstName,
    required this.navy,
    required this.waterfallAnimation,
    required this.onHeyFalcon,
    required this.onReport,
    required this.onSos,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          slide.imageAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [navy, slide.accent.withValues(alpha: 0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),

        // Dark top-to-bottom readability scrim
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.58),
                Colors.black.withValues(alpha: 0.30),
                Colors.black.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.55, 1.0],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
          ),
        ),

        // Bottom cascading water-fall fade flowing into page background
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 68,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    c.weatherColor.withValues(alpha: 0.24),
                    c.background.withValues(alpha: 0.72),
                    c.background,
                  ],
                  stops: const [0.0, 0.35, 0.74, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        ),

        // Animated falling water streaks along bottom edge
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 54,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: waterfallAnimation,
              builder: (_, _) => CustomPaint(
                painter: _WaterfallShadePainter(
                  progress: waterfallAnimation.value,
                  waterColor: c.weatherColor,
                ),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status chip (with right clearance for Guide pill)
              Padding(
                padding: const EdgeInsets.only(right: 84),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shield_rounded, color: c.success, size: 14),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'DISASTERSHIELD ACTIVE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Headline + one-line subtext + 3 equal-width buttons
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stay Safe, $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.heroHeadline(Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    slide.subtext,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(Colors.white.withValues(alpha: 0.88)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionButton(
                          icon: Icons.mic_rounded,
                          label: 'Hey Falcon',
                          background: c.falconColor,
                          foreground: Colors.white,
                          onTap: onHeyFalcon,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionButton(
                          icon: Icons.photo_camera_rounded,
                          label: 'Report Hazard',
                          background: Colors.white,
                          foreground: navy,
                          onTap: onReport,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionButton(
                          icon: Icons.emergency_rounded,
                          label: 'Emergency SOS',
                          background: c.danger,
                          foreground: Colors.white,
                          onTap: onSos,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _HeroActionButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.iconBox),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.iconBox),
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 15, color: foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tileLabel(foreground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WaterfallShadePainter extends CustomPainter {
  final double progress;
  final Color waterColor;

  _WaterfallShadePainter({
    required this.progress,
    required this.waterColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const streamCount = 18;
    for (var i = 0; i < streamCount; i++) {
      final x = (size.width / (streamCount + 1)) * (i + 1);
      final phase = (progress + (i * 0.17)) % 1.0;
      final startY = phase * size.height * 0.8;
      final streakLen = 10.0 + (i % 3) * 5.0;
      final endY = (startY + streakLen).clamp(0.0, size.height);
      final alpha = (1.0 - phase) * 0.34;

      paint.color = waterColor.withValues(alpha: alpha);
      canvas.drawLine(Offset(x, startY), Offset(x, endY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterfallShadePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.waterColor != waterColor;
}
