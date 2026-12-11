import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/models/hazard_model.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../voice_sos/presentation/widgets/falcon_voice_modal.dart';
import '../../../atlas/presentation/screens/atlas_command_screen.dart';
import 'evacuation_navigator_modal.dart';

class TelemetryList extends StatelessWidget {
  final List<HazardModel> hazards;
  final GeoCoordinates userCoords;
  final double selectedRadiusKm;
  final ValueChanged<HazardModel> onFocusHazard;

  const TelemetryList({
    super.key,
    required this.hazards,
    required this.userCoords,
    required this.selectedRadiusKm,
    required this.onFocusHazard,
  });

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toInt()} m';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'THREAT TELEMETRY IN PERIMETER',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionLabel(c.textSecondary),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: hazards.isNotEmpty ? c.dangerTint : c.successTint,
                borderRadius: BorderRadius.circular(AppRadii.chip),
              ),
              child: Text(
                '${hazards.length} Detected',
                style: AppTypography.caption(hazards.isNotEmpty ? c.danger : c.success),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        if (hazards.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: c.successTint,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: c.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.iconBox),
                  ),
                  child: Icon(Icons.verified_user_rounded, color: c.success, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Perimeter Secure', style: AppTypography.cardTitle(c.textPrimary)),
                      const SizedBox(height: 2),
                      Text(
                        'Zero critical hazards within ${selectedRadiusKm.toInt()} km radius.',
                        style: AppTypography.bodySmall(c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          ...hazards.take(3).map((h) {
            final dist = LocationService.distanceBetween(userCoords, h.coordinates);
            final isCritical = h.category == 'SEVERE_FLOOD' || h.category == 'BLOCKED_ROAD';
            final tint = isCritical ? c.dangerTint : c.infoTint;
            final accent = isCritical ? c.danger : c.info;

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: c.border, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(AppRadii.iconBox),
                    ),
                    child: Icon(
                      isCritical ? Icons.warning_rounded : Icons.info_rounded,
                      color: accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              h.category.replaceAll('_', ' '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle(c.textPrimary),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tint,
                                borderRadius: BorderRadius.circular(AppRadii.chip),
                              ),
                              child: Text(
                                _formatDistance(dist),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption(accent),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          h.ward,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall(c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Focus map on ${h.ward}',
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      child: TextButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onFocusHazard(h);
                        },
                        icon: Icon(Icons.near_me_rounded, size: 16, color: c.textPrimary),
                        label: Text('Focus', style: AppTypography.tileLabel(c.textPrimary)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: AppSpacing.xl),

        // 2-column equal-width, equal-height Falcon AI & Safe Haven row
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _AssistantQuickCard(
                  icon: Icons.mic_rounded,
                  iconColor: c.falconColor,
                  tintColor: c.falconTint,
                  title: 'Falcon AI',
                  subtitle: 'Hands-free voice dispatch',
                  onTap: () {
                    HapticFeedback.lightImpact();
                    FalconVoiceModal.show(context);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _AssistantQuickCard(
                  icon: Icons.alt_route_rounded,
                  iconColor: c.routesColor,
                  tintColor: c.routesTint,
                  title: 'Safe Haven',
                  subtitle: 'Evacuation & shelters',
                  onTap: () {
                    HapticFeedback.lightImpact();
                    EvacuationNavigatorModal.show(context);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Falcon 12-Agent AI & LoRa Gateway Entry Card
        Semantics(
          button: true,
          label: 'Open Falcon 12-Agent AI & LoRa Gateway',
          child: Material(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.card),
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AtlasCommandScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.infoTint,
                        borderRadius: BorderRadius.circular(AppRadii.iconBox),
                      ),
                      child: Icon(Icons.hub_rounded, color: c.info, size: 20),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Falcon 12-Agent AI & LoRa',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardTitle(c.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Orchestrator, ESP32 sensors & human approvals',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption(c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 14, color: c.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AssistantQuickCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color tintColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AssistantQuickCard({
    required this.icon,
    required this.iconColor,
    required this.tintColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return Semantics(
      button: true,
      label: '$title, $subtitle',
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.card),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: c.border, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tintColor,
                    borderRadius: BorderRadius.circular(AppRadii.iconBox),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(c.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(c.textSecondary),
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
