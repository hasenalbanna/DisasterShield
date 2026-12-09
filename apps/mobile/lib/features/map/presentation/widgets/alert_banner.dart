import 'package:flutter/material.dart';
import '../../../../core/models/hazard_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class AlertBanner extends StatelessWidget {
  final HazardModel hazard;
  final double distanceMeters;
  final VoidCallback onFocus;
  final VoidCallback onDismiss;

  const AlertBanner({
    super.key,
    required this.hazard,
    required this.distanceMeters,
    required this.onFocus,
    required this.onDismiss,
  });

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km away';
    }
    return '${meters.toInt()} m away';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final isImmediate = distanceMeters < 1000;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: isImmediate ? c.danger : c.border,
          width: isImmediate ? 1.2 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.dangerTint,
              borderRadius: BorderRadius.circular(AppRadii.iconBox),
            ),
            child: Icon(Icons.warning_rounded, color: c.danger, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      hazard.category.replaceAll('_', ' '),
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
                        color: c.dangerTint,
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                      ),
                      child: Text(
                        _formatDistance(distanceMeters),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(c.danger),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  hazard.ward,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall(c.textSecondary),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Focus on hazard',
            child: IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(Icons.near_me_rounded, size: 20, color: c.textPrimary),
              tooltip: 'Focus on Hazard',
              onPressed: onFocus,
            ),
          ),
          Semantics(
            button: true,
            label: 'Dismiss alert',
            child: IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(Icons.close_rounded, size: 20, color: c.textSecondary),
              tooltip: 'Dismiss',
              onPressed: onDismiss,
            ),
          ),
        ],
      ),
    );
  }
}
