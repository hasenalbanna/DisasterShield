import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class FloatingGlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const FloatingGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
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
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: c.surface.withValues(alpha: isDark ? 0.90 : 0.94),
                  borderRadius: BorderRadius.circular(AppRadii.nav),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      context: context,
                      index: 0,
                      icon: Icons.radar_rounded,
                      label: 'Radar',
                    ),
                    _buildNavItem(
                      context: context,
                      index: 1,
                      icon: Icons.photo_camera_rounded,
                      label: 'Report',
                    ),
                    _buildCenterSosButton(context),
                    _buildNavItem(
                      context: context,
                      index: 3,
                      icon: Icons.insights_rounded,
                      label: 'Tracker',
                    ),
                    _buildNavItem(
                      context: context,
                      index: 4,
                      icon: Icons.verified_user_rounded,
                      label: 'Safety',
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
                color: isSelected ? c.surfaceAlt : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.tile),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: isSelected ? c.textPrimary : c.textSecondary,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      isSelected ? c.textPrimary : c.textSecondary,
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
}
