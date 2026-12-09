import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../voice_sos/presentation/widgets/falcon_voice_modal.dart';
import 'evacuation_navigator_modal.dart';
import 'feature_tile.dart';
import 'flood_depth_finder_modal.dart';

class CommandGrid extends ConsumerWidget {
  final VoidCallback onExpandRadar;

  const CommandGrid({
    super.key,
    required this.onExpandRadar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.dsColors;

    final tiles = [
      (
        label: 'Radar',
        icon: Icons.radar_rounded,
        color: c.radarColor,
        tint: c.radarTint,
        isSos: false,
        onTap: onExpandRadar,
      ),
      (
        label: 'Report',
        icon: Icons.photo_camera_rounded,
        color: c.reportColor,
        tint: c.reportTint,
        isSos: false,
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(1),
      ),
      (
        label: 'SOS',
        icon: Icons.emergency_rounded,
        color: c.sosColor,
        tint: c.sosTint,
        isSos: true,
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(2),
      ),
      (
        label: 'Tracker',
        icon: Icons.location_on_rounded,
        color: c.trackerColor,
        tint: c.trackerTint,
        isSos: false,
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(3),
      ),
      (
        label: 'Safety',
        icon: Icons.verified_user_rounded,
        color: c.safetyColor,
        tint: c.safetyTint,
        isSos: false,
        onTap: () => ref.read(bottomNavIndexProvider.notifier).setIndex(4),
      ),
      (
        label: 'Weather',
        icon: Icons.thunderstorm_rounded,
        color: c.weatherColor,
        tint: c.weatherTint,
        isSos: false,
        onTap: () => FloodDepthFinderModal.show(context),
      ),
      (
        label: 'Routes',
        icon: Icons.alt_route_rounded,
        color: c.routesColor,
        tint: c.routesTint,
        isSos: false,
        onTap: () => EvacuationNavigatorModal.show(context),
      ),
      (
        label: 'Falcon AI',
        icon: Icons.mic_rounded,
        color: c.falconColor,
        tint: c.falconTint,
        isSos: false,
        onTap: () => FalconVoiceModal.show(context),
      ),
    ];

    return Column(
      key: commandCenterCoachKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'DISASTER COMMAND CENTER',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionLabel(c.textSecondary),
              ),
            ),
            Semantics(
              button: true,
              label: 'Open Safe Routes',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                child: TextButton.icon(
                  onPressed: () => EvacuationNavigatorModal.show(context),
                  iconAlignment: IconAlignment.end,
                  icon: Icon(Icons.arrow_forward_rounded, size: 16, color: c.routesColor),
                  label: Text(
                    'Safe Routes',
                    style: AppTypography.bodySmall(c.routesColor),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tiles.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: AppSpacing.gridGap,
            mainAxisSpacing: AppSpacing.gridGap,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) {
            final item = tiles[index];
            return FeatureTile(
              label: item.label,
              icon: item.icon,
              iconColor: item.color,
              tintColor: item.tint,
              index: index,
              isSos: item.isSos,
              onTap: item.onTap,
            );
          },
        ),
      ],
    );
  }
}
