import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class RadarMapCard extends StatelessWidget {
  final Widget mapWidget;
  final int pinCount;
  final double selectedRadiusKm;
  final String selectedCategory;
  final LatLng userCenter;
  final int totalHazardsCount;
  final VoidCallback onToggleFullScreen;
  final VoidCallback onToggleRadius;
  final VoidCallback onRecenter;
  final ValueChanged<String> onCategorySelected;

  const RadarMapCard({
    super.key,
    required this.mapWidget,
    required this.pinCount,
    required this.selectedRadiusKm,
    required this.selectedCategory,
    required this.userCenter,
    required this.totalHazardsCount,
    required this.onToggleFullScreen,
    required this.onToggleRadius,
    required this.onRecenter,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    final categories = [
      (key: 'ALL', label: 'All ($totalHazardsCount)', icon: Icons.layers_rounded),
      (key: 'SEVERE_FLOOD', label: 'Floods', icon: Icons.waves_rounded),
      (key: 'POWER_HAZARD', label: 'Power', icon: Icons.bolt_rounded),
      (key: 'BLOCKED_ROAD', label: 'Roads', icon: Icons.block_rounded),
      (key: 'FALLEN_TREE', label: 'Trees', icon: Icons.park_rounded),
      (key: 'LANDSLIDE', label: 'Landslide', icon: Icons.landscape_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: red live dot + title + pin count badge | Full View button
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: c.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'LIVE THREAT RADAR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sectionLabel(c.textPrimary),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                        ),
                        child: Text(
                          '$pinCount pins',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Semantics(
                button: true,
                label: 'Open Full View Map',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: TextButton.icon(
                    onPressed: onToggleFullScreen,
                    icon: Icon(Icons.open_in_full_rounded, size: 16, color: c.textPrimary),
                    label: Text('Full View', style: AppTypography.tileLabel(c.textPrimary)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Map container: height 220, radius 20, clipped
          SizedBox(
            height: 220,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: Stack(
                children: [
                  Positioned.fill(child: mapWidget),

                  // Tap-to-expand overlay hotspot (leaves controls clickable)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: onToggleFullScreen,
                    ),
                  ),

                  // Radius chip bottom-left at 12 inset
                  Positioned(
                    left: AppSpacing.md,
                    bottom: AppSpacing.md,
                    child: Semantics(
                      button: true,
                      label: 'Change scan radius, currently ${selectedRadiusKm.toInt()} km',
                      child: Material(
                        color: c.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onToggleRadius();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadii.chip),
                              border: Border.all(color: c.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.radar_rounded, size: 16, color: c.radarColor),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  '${selectedRadiusKm.toInt()} km',
                                  style: AppTypography.tileLabel(c.textPrimary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Locate-me button bottom-right at 12 inset
                  Positioned(
                    right: AppSpacing.md,
                    bottom: AppSpacing.md,
                    child: Semantics(
                      button: true,
                      label: 'Recenter map to my location',
                      child: Material(
                        color: c.surface.withValues(alpha: 0.94),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onRecenter();
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: c.border),
                            ),
                            child: Icon(Icons.my_location_rounded, size: 18, color: c.textPrimary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Category chips in horizontal ListView, height 40, 8 gap, leading icon 18
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = selectedCategory == cat.key;
                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: 'Filter by ${cat.label}',
                  child: Material(
                    color: isSelected ? c.navy : c.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onCategorySelected(cat.key);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cat.icon,
                              size: 18,
                              color: isSelected ? Colors.white : c.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              cat.label,
                              style: AppTypography.tileLabel(
                                isSelected ? Colors.white : c.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
