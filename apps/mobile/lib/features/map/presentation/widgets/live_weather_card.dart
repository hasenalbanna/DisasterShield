import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/open_meteo_weather_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class LiveWeatherCard extends ConsumerStatefulWidget {
  final bool fullWidth;

  const LiveWeatherCard({
    super.key,
    this.fullWidth = true,
  });

  @override
  ConsumerState<LiveWeatherCard> createState() => _LiveWeatherCardState();
}

class _LiveWeatherCardState extends ConsumerState<LiveWeatherCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final weatherAsync = ref.watch(liveWeatherProvider);
    final coords = ref.watch(currentLocationProvider).value ??
        LocationService.defaultCoordinates;
    final w = weatherAsync.value ??
        OpenMeteoWeatherService.fallbackSnapshot(
          coords.latitude,
          coords.longitude,
        );

    final threatColor = switch (w.floodThreatLevel) {
      'CRITICAL' => c.danger,
      'HIGH' => c.warning,
      'MODERATE' => c.info,
      _ => c.success,
    };
    final threatTint = switch (w.floodThreatLevel) {
      'CRITICAL' => c.dangerTint,
      'HIGH' => c.warningTint,
      'MODERATE' => c.infoTint,
      _ => c.successTint,
    };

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
                            color: w.isLive ? c.success : c.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            w.isLive
                                ? 'LIVE · OPEN-METEO'
                                : 'METEOROLOGICAL INTELLIGENCE',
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
                      color: threatTint,
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                    ),
                    child: Text(
                      w.watchLevel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(threatColor),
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
                    child: Icon(
                      OpenMeteoWeatherService.iconForWeatherCode(w.weatherCode),
                      color: c.weatherColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    '${w.temperatureC.round()}°C',
                    style: AppTypography.title(c.textPrimary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.conditionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body(c.textSecondary),
                        ),
                        Text(
                          '${w.nearestBasin.name} · 24h: ${w.forecast24hRainMm.toStringAsFixed(1)} mm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ],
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
                        value: '${w.rainMmPerHour.toStringAsFixed(1)} mm/h',
                        label: 'Rain',
                        color: c.info,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.air_rounded,
                        value: '${w.windSpeedKmh.round()} km/h',
                        label: 'Wind',
                        color: c.warning,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.speed_rounded,
                        value: '${w.pressureHpa.round()} hPa',
                        label: 'Pressure',
                        color: c.reportColor,
                        labelColor: c.textSecondary,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(
                      child: _WeatherStatTile(
                        icon: Icons.waves_rounded,
                        value: w.floodThreatLevel,
                        label: 'Flood',
                        color: threatColor,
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
                  'OPEN-METEO HOURLY & BASIN PREDICTION',
                  style: AppTypography.sectionLabel(c.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    for (var i = 0; i < w.hourlyForecast.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _ForecastChip(
                          w.hourlyForecast[i].hourLabel,
                          '${w.hourlyForecast[i].rainProbabilityPct}%',
                          OpenMeteoWeatherService.iconForWeatherCode(
                            w.hourlyForecast[i].weatherCode,
                          ),
                          c,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${w.nearestBasin.name} (${w.nearestBasinDistanceKm.toStringAsFixed(1)} km away) · ${w.nearestBasin.districts}. Peak: ${w.nearestBasin.monsoonPeak}.',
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
