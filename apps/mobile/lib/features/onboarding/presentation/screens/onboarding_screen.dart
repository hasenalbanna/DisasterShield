import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';

class _OnboardingSlideData {
  final String badge;
  final String title;
  final String description;
  final String tabHint;
  final IconData icon;
  final Color accentColor;
  final String? imageAsset;
  final List<String> highlights;

  const _OnboardingSlideData({
    required this.badge,
    required this.title,
    required this.description,
    required this.tabHint,
    required this.icon,
    required this.accentColor,
    this.imageAsset,
    required this.highlights,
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

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      badge: 'STEP 1 • LIVE RADAR',
      title: 'Monitor Nearby\nDisaster Threats',
      description:
          'Track real-time floods, downed power lines, landslides, and blocked roads around your GPS location using the Live Threat Radar Map.',
      tabHint: 'Radar Tab (Home)',
      icon: Icons.radar_rounded,
      accentColor: Color(0xFF0284C7),
      imageAsset: 'assets/images/onboarding_radar.jpg',
      highlights: [
        'Adjust scan radius from 1 km to 10 km',
        'Filter by Floods, Power Lines, Roads & Landslides',
        'Tap the map card anytime for Fullscreen Radar',
      ],
    ),
    _OnboardingSlideData(
      badge: 'STEP 2 • HAZARD ZONES',
      title: 'Identify Dangerous\nLocations Fast',
      description:
          'Spot high-risk danger perimeters marked in red and blue rings, verify neighbor reports, and check Flood Depth & Weather Threat levels.',
      tabHint: 'Radar & Weather Card',
      icon: Icons.warning_amber_rounded,
      accentColor: Color(0xFFD97706),
      imageAsset: 'assets/images/flood.png',
      highlights: [
        'Live proximity alert banner shows nearest hazard',
        'Tap Focus to jump straight to any threat pin',
        'Confirm or reject active hazards for neighbors',
      ],
    ),
    _OnboardingSlideData(
      badge: 'STEP 3 • CROWDSOURCE',
      title: 'Report an Emergency\nin Seconds',
      description:
          'Capture a photo, drop an exact hazard pin on the map, set the danger radius, and broadcast verified alerts to everyone nearby.',
      tabHint: 'Report Tab',
      icon: Icons.add_a_photo_rounded,
      accentColor: Color(0xFF7C3AED),
      imageAsset: 'assets/images/power_hazard.png',
      highlights: [
        'Zero-cost compressed photo evidence upload',
        'Custom map pin placement & people-at-risk count',
        'Offline queue saves reports if signal drops',
      ],
    ),
    _OnboardingSlideData(
      badge: 'STEP 4 • HANDS-FREE',
      title: 'Instant Voice & Hold\nSOS Assistance',
      description:
          'When your hands are trapped or injured, tap "Hey Falcon" or hold the red SOS button for 3 seconds to trigger rescue dispatch and sirens.',
      tabHint: 'SOS Tab & Hey Falcon',
      icon: Icons.sos_rounded,
      accentColor: Color(0xFFDC2626),
      highlights: [
        'Hands-free "Hey Falcon" voice command dispatch',
        '3-second Hold SOS with acoustic siren & strobe',
        'Built-in K9 rescue whistle & Morse code beacon',
      ],
    ),
    _OnboardingSlideData(
      badge: 'STEP 5 • SURVIVAL HUB',
      title: 'Access Offline\nSafety Information',
      description:
          'Reach Evacuation Navigators, Safe Zones, First-Aid Playbooks, Blackbox GPS sync, and 1-tap WhatsApp SOS for family contacts.',
      tabHint: 'Safety Tab & Tracker',
      icon: Icons.verified_user_rounded,
      accentColor: Color(0xFF059669),
      highlights: [
        'Evacuation routes & nearby shelter directory',
        'Emergency playbooks & offline safety check-in',
        'Track submitted reports in the Tracker tab',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishGuide() async {
    if (widget.isReplay) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishGuide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final slide = _slides[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    // Top bar: Brand + Skip
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.shield,
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'DisasterShield',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                                  ),
                                  Text(
                                    'Quick Start Guide',
                                    style: TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: _finishGuide,
                            child: Text(
                              widget.isReplay ? 'Close' : 'Skip',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // PageView
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        onPageChanged: (index) => setState(() => _currentPage = index),
                        itemBuilder: (context, index) {
                          return _buildSlide(_slides[index], isDark, constraints.maxHeight);
                        },
                      ),
                    ),

                    // Bottom indicator + Next / Get Started button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_slides.length, (idx) {
                              final isActive = idx == _currentPage;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                height: 7,
                                width: isActive ? 24 : 7,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? slide.accentColor
                                      : (isDark ? Colors.white24 : Colors.black12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: slide.accentColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _nextPage,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _currentPage == _slides.length - 1
                                        ? (widget.isReplay ? 'Back to Dashboard' : 'Get Started')
                                        : 'Continue',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    _currentPage == _slides.length - 1
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlide(_OnboardingSlideData slide, bool isDark, double availableHeight) {
    final compact = availableHeight < 680;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Visual Illustration Card
          Container(
            width: double.infinity,
            height: compact ? 180 : 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  slide.accentColor.withValues(alpha: isDark ? 0.28 : 0.14),
                  slide.accentColor.withValues(alpha: isDark ? 0.08 : 0.04),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: slide.accentColor.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (slide.imageAsset != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(21),
                    child: Image.asset(
                      slide.imageAsset!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _buildFallbackArtwork(slide),
                    ),
                  )
                else
                  _buildFallbackArtwork(slide),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F1014).withValues(alpha: 0.88)
                          : Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: slide.accentColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      slide.badge,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: slide.accentColor,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: slide.accentColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(slide.icon, size: 13, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          slide.tabHint,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Title & Description
          Text(
            slide.title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              height: 1.15,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slide.description,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),

          const SizedBox(height: 18),

          // Highlights Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF111114) : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: slide.highlights.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 17, color: slide.accentColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackArtwork(_OnboardingSlideData slide) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: slide.accentColor.withValues(alpha: 0.18),
        shape: BoxShape.circle,
        border: Border.all(color: slide.accentColor.withValues(alpha: 0.45), width: 2),
      ),
      child: Icon(slide.icon, size: 46, color: slide.accentColor),
    );
  }
}
