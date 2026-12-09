import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/storm_risk_calculator.dart';
import '../../data/storm_watch_service.dart';
import '../screens/storm_watch_screen.dart';

class StormWatchEntryCard extends ConsumerWidget {
  const StormWatchEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.dsColors;
    final state = ref.watch(stormWatchProvider);
    final assessment = state.assessment;

    final ({Color color, String label}) badge = state.dataUnavailable
        ? (color: c.danger, label: 'UNAVAILABLE')
        : assessment == null
            ? (color: c.info, label: 'LOADING')
            : switch (assessment.band) {
                StormRiskBand.low => (color: c.success, label: 'LOW · ${assessment.scaledScore}'),
                StormRiskBand.moderate => (
                    color: const Color(0xFFEAB308),
                    label: 'MODERATE · ${assessment.scaledScore}',
                  ),
                StormRiskBand.high => (
                    color: const Color(0xFFF97316),
                    label: 'HIGH · ${assessment.scaledScore}',
                  ),
                StormRiskBand.severe => (color: c.danger, label: 'SEVERE · ${assessment.scaledScore}'),
              };

    return Semantics(
      button: true,
      label: 'Open Storm Watch Terminal',
      child: Material(
        color: c.navy,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.card),
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StormWatchScreen()),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: badge.color.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: badge.color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadii.iconBox),
                  ),
                  child: Icon(Icons.cyclone_rounded, color: badge.color, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Storm Watch Terminal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '72h Sri Lanka risk score & safety guidance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall(Colors.white.withValues(alpha: 0.72)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badge.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                  ),
                  child: Text(
                    badge.label,
                    style: AppTypography.caption(badge.color),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
