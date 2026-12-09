import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class LiveWeatherCard extends StatefulWidget {
  final bool fullWidth;

  const LiveWeatherCard({
    super.key,
    this.fullWidth = true,
  });

  @override
  State<LiveWeatherCard> createState() => _LiveWeatherCardState();
}

class _LiveWeatherCardState extends State<LiveWeatherCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return Semantics(
      button: true,
      label: 'Weather Intelligence Card, tap to ${_isExpanded ? 'collapse' : 'expand'} forecast',
      child: GestureDetector(
        onTap: () => setState(() => _isExpanded = !_isExpanded),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeInOut,
          width: widget.fullWidth ? double.infinity : (_isExpanded ? 320 : 260),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: c.border, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Badge & Watch Level
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            'METEOROLOGICAL PRIVILEGE',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sectionLabel(c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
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
                      'WATCH LVL 3',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(c.danger),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Middle Row: Icon + Temp + Condition + Chevron
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.weatherTint,
                      borderRadius: BorderRadius.circular(AppRadii.iconBox),
                    ),
                    child: Icon(Icons.thunderstorm_rounded, color: c.weatherColor, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text('28°C', style: AppTypography.title(c.textPrimary)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Heavy Monsoon Rain',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(c.textSecondary),
                    ),
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: c.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // 4 Stats in one Row with Expanded children & thin dividers
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.water_drop_rounded,
                        value: '82 mm/h',
                        label: 'Rain',
                        color: c.info,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.air_rounded,
                        value: '44 km/h',
                        label: 'Wind',
                        color: c.warning,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.speed_rounded,
                        value: '994 hPa',
                        label: 'Pressure',
                        color: c.reportColor,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.waves_rounded,
                        value: 'CRITICAL',
                        label: 'Flood',
                        color: c.danger,
                        labelColor: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              if (_isExpanded) ...[
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: c.border),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'DOPPLER SATELLITE FORECAST',
                  style: AppTypography.sectionLabel(c.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(child: _ForecastChip('18:00', '88%', Icons.thunderstorm_rounded, c)),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: _ForecastChip('19:00', '95%', Icons.water_drop_rounded, c)),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: _ForecastChip('20:00', '92%', Icons.thunderstorm_rounded, c)),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: _ForecastChip('21:00', '70%', Icons.cloudy_snowing, c)),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: _ForecastChip('22:00', '45%', Icons.cloud_rounded, c)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Catchment soil saturation at 94%. Move assets to higher ground.',
                  style: AppTypography.bodySmall(c.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherStatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color labelColor;

  const _WeatherStatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.tileLabel(color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption(labelColor),
          ),
        ],
      ),
    );
  }
}

class _ForecastChip extends StatelessWidget {
  final String hour;
  final String rainChance;
  final IconData icon;
  final DisasterShieldColors c;

  const _ForecastChip(this.hour, this.rainChance, this.icon, this.c);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.iconBox),
      ),
      child: Column(
        children: [
          Text(hour, style: AppTypography.caption(c.textSecondary)),
          const SizedBox(height: AppSpacing.xs),
          Icon(icon, size: 14, color: c.weatherColor),
          const SizedBox(height: 2),
          Text(rainChance, style: AppTypography.tileLabel(c.textPrimary)),
        ],
      ),
    );
  }
}
