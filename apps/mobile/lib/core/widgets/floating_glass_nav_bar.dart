import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../../features/safety_game/safety_quest_game.dart';

class FloatingGlassNavBar extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const FloatingGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final navContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: const Color(0xFF181C24).withValues(alpha: kIsWeb ? 0.96 : 0.92),
        borderRadius: BorderRadius.circular(AppRadii.nav),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            context: context,
            index: 0,
            icon: Icons.radar_rounded,
            label: s.navRadar,
          ),
          _buildNavItem(
            context: context,
            index: 1,
            icon: Icons.photo_camera_rounded,
            label: s.navReport,
          ),
          _buildCenterSosButton(context),
          _buildNavItem(
            context: context,
            index: 3,
            icon: Icons.insights_rounded,
            label: s.navTracker,
          ),
          _buildNavItem(
            context: context,
            index: 4,
            icon: Icons.verified_user_rounded,
            label: s.navSafety,
          ),
          _buildPremiumGameButton(context, s.navQuest),
        ],
      ),
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: RepaintBoundary(
          child: Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              0,
              AppSpacing.screenPadding,
              AppSpacing.md,
            ),
            height: 64,
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.nav),
              boxShadow: AppElevation.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.nav),
              child: kIsWeb
                  ? navContent
                  : BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: navContent,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required String label,
  }) {
    final c = context.dsColors;
    final isSelected = currentIndex == index;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$label tab',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onIndexChanged(index);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: 2),
              decoration: BoxDecoration(
                color: isSelected ? c.sosColor : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.chip),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.72),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterSosButton(BuildContext context) {
    final c = context.dsColors;
    final isSelected = currentIndex == 2;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: 'Emergency SOS tab',
        child: GestureDetector(
          key: sosButtonCoachKey,
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.mediumImpact();
            onIndexChanged(2);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: c.danger,
                  borderRadius: BorderRadius.circular(AppRadii.tile),
                  boxShadow: AppElevation.cardShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emergency_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'SOS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tileLabel(Colors.white),
                      ),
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

  Widget _buildPremiumGameButton(BuildContext context, String questLabel) {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Play Safety Quest kids game',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SafetyQuestScreen()),
            );
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFF59E0B).withValues(alpha: 0.18),
                  const Color(0xFFEC4899).withValues(alpha: 0.16),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadii.chip),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.sports_esports_rounded,
                  size: 19,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: Text(
                    questLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(Colors.white),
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
