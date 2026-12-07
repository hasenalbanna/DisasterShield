import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/user_profile_model.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/auth_service.dart';
import '../../../onboarding/presentation/screens/onboarding_screen.dart';
import '../../../voice_sos/presentation/widgets/falcon_voice_modal.dart';
import 'evacuation_navigator_modal.dart';
import 'flood_depth_finder_modal.dart';

class HomeHeroBanner extends StatelessWidget {
  final VoidCallback onOpenRadar;
  final VoidCallback onOpenReport;
  final VoidCallback onOpenSos;

  const HomeHeroBanner({
    super.key,
    required this.onOpenRadar,
    required this.onOpenReport,
    required this.onOpenSos,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<UserProfileModel?>(
      valueListenable: AuthService.activeProfileNotifier,
      builder: (context, profile, _) {
        final firstName = (profile?.displayName.isNotEmpty == true)
            ? profile!.displayName.split(' ').first
            : 'Responder';
        final ward = profile?.ward ?? 'Sector 12 • Active Monitoring';

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                // Preparedness Hero Artwork Background
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/hero_preparedness.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ),

                // High-contrast Scrim for Text Legibility
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF090D16).withValues(alpha: 0.90),
                          const Color(0xFF0B1324).withValues(alpha: 0.72),
                          const Color(0xFF0F172A).withValues(alpha: 0.55),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),

                // Foreground Content
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Shield Status Pill + Quick Guide Replay
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.shield_rounded, color: Color(0xFF38BDF8), size: 13),
                                SizedBox(width: 5),
                                Text(
                                  'DISASTERSHIELD ACTIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OnboardingScreen(isReplay: true),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.menu_book_rounded, color: Colors.white70, size: 12),
                                  SizedBox(width: 4),
                                  Text(
                                    'Guide',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Welcome Message
                      Text(
                        'Stay Safe, $firstName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Real-time threat radar, hands-free SOS & community alerts for $ward.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Quick-Access Action Pills
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _HeroQuickButton(
                            icon: Icons.mic_rounded,
                            label: 'Hey Falcon',
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            onTap: () => FalconVoiceModal.show(context),
                          ),
                          _HeroQuickButton(
                            icon: Icons.add_a_photo_rounded,
                            label: 'Report Hazard',
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0F172A),
                            onTap: onOpenReport,
                          ),
                          _HeroQuickButton(
                            icon: Icons.bolt_rounded,
                            label: 'Emergency SOS',
                            backgroundColor: Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                            borderColor: Colors.white.withValues(alpha: 0.3),
                            onTap: onOpenSos,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroQuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _HeroQuickButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: borderColor != null ? Border.all(color: borderColor!) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: foregroundColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: foregroundColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeFeatureDiscoveryGrid extends ConsumerWidget {
  final VoidCallback onExpandRadar;

  const HomeFeatureDiscoveryGrid({
    super.key,
    required this.onExpandRadar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final crossAxisCount = screenWidth >= 680 ? 3 : 2;

    final cards = [
      _FeatureCardItem(
        title: 'Live Disaster Radar',
        subtitle: 'Full threat map & pins',
        icon: Icons.radar_rounded,
        accent: const Color(0xFF0284C7),
        imageAsset: 'assets/images/onboarding_radar.jpg',
        onTap: onExpandRadar,
      ),
      _FeatureCardItem(
        title: 'Emergency Reporting',
        subtitle: 'Photo & GPS pin alert',
        icon: Icons.add_photo_alternate_rounded,
        accent: const Color(0xFF7C3AED),
        imageAsset: 'assets/images/power_hazard.png',
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(1),
      ),
      _FeatureCardItem(
        title: 'SOS Assistance',
        subtitle: 'Hold SOS, siren & strobe',
        icon: Icons.sos_rounded,
        accent: const Color(0xFFDC2626),
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(2),
      ),
      _FeatureCardItem(
        title: 'Location Tracking',
        subtitle: 'Case & ward alert tracker',
        icon: Icons.insights_rounded,
        accent: const Color(0xFFD97706),
        imageAsset: 'assets/images/landslide.png',
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(3),
      ),
      _FeatureCardItem(
        title: 'Safety Information',
        subtitle: 'Safe zones & playbooks',
        icon: Icons.verified_user_rounded,
        accent: const Color(0xFF059669),
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(4),
      ),
      _FeatureCardItem(
        title: 'Weather & Flood',
        subtitle: 'Flood depth & safe routes',
        icon: Icons.waves_rounded,
        accent: const Color(0xFF0EA5E9),
        imageAsset: 'assets/images/flood.png',
        onTap: () => FloodDepthFinderModal.show(context),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DISASTER COMMAND CENTER',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => EvacuationNavigatorModal.show(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.alt_route_rounded, size: 13, color: Color(0xFF059669)),
                    SizedBox(width: 4),
                    Text(
                      'Safe Routes',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: screenWidth < 360 ? 1.5 : 1.78,
          ),
          itemBuilder: (context, index) => _FeatureDiscoveryCard(
            item: cards[index],
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _FeatureCardItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String? imageAsset;
  final VoidCallback onTap;

  const _FeatureCardItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.imageAsset,
    required this.onTap,
  });
}

class _FeatureDiscoveryCard extends StatelessWidget {
  final _FeatureCardItem item;
  final bool isDark;

  const _FeatureDiscoveryCard({
    required this.item,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? const Color(0xFF111114) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: item.onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? item.accent.withValues(alpha: 0.28)
                  : const Color(0xFFE5E7EB),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                if (item.imageAsset != null)
                  Positioned(
                    right: -12,
                    bottom: -12,
                    width: 68,
                    height: 68,
                    child: Opacity(
                      opacity: isDark ? 0.16 : 0.12,
                      child: Image.asset(
                        item.imageAsset!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: item.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(item.icon, size: 18, color: item.accent),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: isDark ? Colors.white38 : Colors.black26,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                        ],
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
