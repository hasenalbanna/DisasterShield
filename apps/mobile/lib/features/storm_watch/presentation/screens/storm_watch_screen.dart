import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/emergency_contacts_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../profile/presentation/widgets/safe_zones_modal.dart';
import '../../data/storm_risk_calculator.dart';
import '../../data/storm_risk_config.dart';
import '../../data/storm_watch_service.dart';
import '../widgets/sri_lanka_storm_track_card.dart';
import '../widgets/storm_trend_chart.dart';
import '../widgets/storm_vortex_globe.dart';

class StormWatchScreen extends ConsumerStatefulWidget {
  const StormWatchScreen({super.key});

  @override
  ConsumerState<StormWatchScreen> createState() => _StormWatchScreenState();
}

class _StormWatchScreenState extends ConsumerState<StormWatchScreen> {
  final Set<String> _expandedSignals = {};

  // Demo Simulation state (default OFF)
  bool _simulationMode = false;
  double _simGustKmh = 42.0;
  double _simRain24hMm = 35.0;
  double _simPressureHpa = 1004.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(stormWatchProvider.notifier).loadIfNeeded();
    });
  }

  String _formatUpdatedAgo(DateTime? updatedAt) {
    if (updatedAt == null) return 'Unknown';
    final diff = DateTime.now().difference(updatedAt);
    if (diff.inMinutes < 1) return 'Updated just now';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
    return 'Updated ${diff.inDays}d ago';
  }

  String _formatTimestamp(DateTime? updatedAt) {
    if (updatedAt == null) return 'N/A';
    final local = updatedAt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} $hh:$mm';
  }

  ({Color color, Color tint, String label}) _bandStyle(
    StormRiskBand band,
    DisasterShieldColors c,
  ) {
    return switch (band) {
      StormRiskBand.low => (color: c.success, tint: c.successTint, label: 'LOW'),
      StormRiskBand.moderate => (
          color: const Color(0xFFEAB308),
          tint: c.warningTint,
          label: 'MODERATE',
        ),
      StormRiskBand.high => (
          color: const Color(0xFFF97316),
          tint: c.trackerTint,
          label: 'HIGH',
        ),
      StormRiskBand.severe => (
          color: c.danger,
          tint: c.dangerTint,
          label: 'SEVERE',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final state = ref.watch(stormWatchProvider);

    final StormRiskAssessment? activeAssessment = _simulationMode
        ? StormRiskCalculator.assessFromValues(
            peakGust24hKmh: _simGustKmh,
            rain24hMm: _simRain24hMm,
            rain72hMm: _simRain24hMm * 1.8,
            currentPressureHpa: _simPressureHpa,
            pressureDrop24hHpa: math.max(0.0, 1010.0 - _simPressureHpa),
            hourlyTrend: state.assessment?.hourlyTrend ?? const [],
            isSimulation: true,
          )
        : state.assessment;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Storm Watch Terminal', style: AppTypography.title(c.textPrimary)),
        actions: [
          Semantics(
            button: true,
            label: 'Refresh Storm Watch forecast',
            child: IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(Icons.refresh_rounded, color: c.textPrimary),
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(stormWatchProvider.notifier).loadIfNeeded(forceRefresh: true);
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_simulationMode)
            Container(
              width: double.infinity,
              color: c.danger,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      '${StormRiskConfig.simulationBannerText} (Notifications disabled)',
                      textAlign: TextAlign.center,
                      style: AppTypography.tileLabel(Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(stormWatchProvider.notifier)
                  .loadIfNeeded(forceRefresh: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.md,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location selector + Simulation toggle
                    _buildControlsBar(c, state),
                    const SizedBox(height: AppSpacing.md),

                    if (_simulationMode) ...[
                      _buildSimulationPanel(c),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (state.isOutdated && !_simulationMode) ...[
                      _buildOutdatedBanner(c, state.lastUpdatedAt),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (state.isLoading && activeAssessment == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (state.dataUnavailable && !_simulationMode)
                      _buildDataUnavailableCard(c)
                    else if (activeAssessment != null) ...[
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final scoreCard = StormVortexGlobe(
                            assessment: activeAssessment,
                            bandColor: _bandStyle(activeAssessment.band, c).color,
                            bandLabel: _bandStyle(activeAssessment.band, c).label,
                            updatedLabel: _simulationMode
                                ? 'Simulation Mode'
                                : _formatUpdatedAgo(state.lastUpdatedAt),
                            locationLabel: state.locationLabel,
                          );
                          final signalsSection =
                              _buildSignalsSection(c, activeAssessment);

                          if (constraints.maxWidth >= 720) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: scoreCard),
                                const SizedBox(width: AppSpacing.lg),
                                Expanded(flex: 6, child: signalsSection),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              scoreCard,
                              const SizedBox(height: AppSpacing.sectionGap),
                              signalsSection,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      SriLankaStormTrackCard(
                        bandColor: _bandStyle(activeAssessment.band, c).color,
                        scaledScore: activeAssessment.scaledScore,
                        isSimulation: _simulationMode,
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      if (activeAssessment.hourlyTrend.isNotEmpty) ...[
                        StormTrendChart(points: activeAssessment.hourlyTrend),
                        const SizedBox(height: AppSpacing.sectionGap),
                      ],
                      _buildSafetyActionsCard(c, activeAssessment.band),
                    ],

                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      StormRiskConfig.footerText(_formatTimestamp(state.lastUpdatedAt)),
                      style: AppTypography.caption(c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsBar(DisasterShieldColors c, StormWatchState state) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: const Text('Colombo'),
          selected: !state.usingMyLocation,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            ref.read(stormWatchProvider.notifier).setUseMyLocation(false);
          },
        ),
        ChoiceChip(
          label: const Text('My Location'),
          selected: state.usingMyLocation,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            ref.read(stormWatchProvider.notifier).setUseMyLocation(true);
          },
        ),
        FilterChip(
          label: const Text('Simulation (demo)'),
          selected: _simulationMode,
          selectedColor: c.dangerTint,
          checkmarkColor: c.danger,
          onSelected: (val) {
            HapticFeedback.selectionClick();
            setState(() => _simulationMode = val);
          },
        ),
      ],
    );
  }

  Widget _buildSimulationPanel(DisasterShieldColors c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: c.danger.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DEMO SIMULATION SLIDERS',
            style: AppTypography.sectionLabel(c.danger),
          ),
          const SizedBox(height: AppSpacing.sm),
          _simSlider(
            label: 'Wind Gust: ${_simGustKmh.round()} km/h',
            value: _simGustKmh,
            min: 0,
            max: 110,
            onChanged: (v) => setState(() => _simGustKmh = v),
            c: c,
          ),
          _simSlider(
            label: '24h Rain: ${_simRain24hMm.round()} mm',
            value: _simRain24hMm,
            min: 0,
            max: 150,
            onChanged: (v) => setState(() => _simRain24hMm = v),
            c: c,
          ),
          _simSlider(
            label: 'Pressure: ${_simPressureHpa.round()} hPa',
            value: _simPressureHpa,
            min: 980,
            max: 1020,
            onChanged: (v) => setState(() => _simPressureHpa = v),
            c: c,
          ),
        ],
      ),
    );
  }

  Widget _simSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    required DisasterShieldColors c,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySmall(c.textPrimary)),
        Slider(
          value: value,
          min: min,
          max: max,
          activeColor: c.danger,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildOutdatedBanner(DisasterShieldColors c, DateTime? lastUpdated) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.warningTint,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: c.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.history_toggle_off_rounded, color: c.warning, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Outdated: last updated ${_formatTimestamp(lastUpdated)}. Pull to retry.',
              style: AppTypography.bodySmall(c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataUnavailableCard(DisasterShieldColors c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: c.navy,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: c.danger.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: c.danger, size: 36),
          const SizedBox(height: AppSpacing.md),
          Text(
            'DATA UNAVAILABLE',
            style: AppTypography.title(Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Unable to reach Open-Meteo forecast service and no cached data is stored. ${StormRiskConfig.officialWarningNote}',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall(Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(stormWatchProvider.notifier).loadIfNeeded(forceRefresh: true);
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  List<double> _sparklineValuesForSignal(
    String signalId,
    StormRiskAssessment assessment,
  ) {
    final pts = assessment.hourlyTrend.take(24).toList();
    if (pts.isEmpty) return const [];
    return switch (signalId) {
      'wind_gust' => pts.map((p) => p.windGustKmh).toList(),
      'rain_24h' || 'rain_72h' => pts.map((p) => p.precipitationMm).toList(),
      'pressure' => pts.map((p) => p.surfacePressureHpa).toList(),
      _ => const [],
    };
  }

  Widget _buildSignalsSection(
    DisasterShieldColors c,
    StormRiskAssessment assessment,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'RISK SIGNALS (TAP TO EXPAND)',
              style: AppTypography.sectionLabel(c.textSecondary),
            ),
            Text(
              'Raw ${assessment.rawScore} / ${StormRiskConfig.activeMaxRawScore}',
              style: AppTypography.caption(c.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...assessment.signals.map((sig) {
          final isExpanded = _expandedSignals.contains(sig.id);
          final barColor = !sig.isAvailable
              ? c.textSecondary
              : (sig.ratio >= 0.7
                  ? c.danger
                  : (sig.ratio >= 0.4 ? c.warning : c.success));

          return Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.tile),
              border: Border.all(color: c.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.tile),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isExpanded) {
                    _expandedSignals.remove(sig.id);
                  } else {
                    _expandedSignals.add(sig.id);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sig.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardTitle(c.textPrimary),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          sig.isAvailable
                              ? '${sig.points} / ${sig.maxPoints} pts'
                              : 'Phase 2',
                          style: AppTypography.tileLabel(barColor),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadii.chip),
                            child: LinearProgressIndicator(
                              value: sig.ratio,
                              minHeight: 6,
                              backgroundColor: c.surfaceAlt,
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 48,
                          height: 18,
                          child: CustomPaint(
                            painter: _SignalSparklinePainter(
                              values: _sparklineValuesForSignal(sig.id, assessment),
                              color: barColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          sig.currentValueLabel,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ],
                    ),
                    if (isExpanded) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        sig.explanation,
                        style: AppTypography.bodySmall(c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSafetyActionsCard(
    DisasterShieldColors c,
    StormRiskBand band,
  ) {
    final bandStyle = _bandStyle(band, c);
    final guidance = switch (band) {
      StormRiskBand.low =>
        'Forecast indicates low storm risk. Maintain normal routines, check local forecasts before coastal or hill travel, and review your nearest shelter.',
      StormRiskBand.moderate =>
        'Forecast indicates moderate weather risk. Charge phones and power banks, clear household drains, and avoid low-lying riverbanks.',
      StormRiskBand.high =>
        'Forecast indicates high storm and flood risk. Prepare an emergency go-bag (ID, medicines, water, torch), move vehicles to higher ground, and identify your nearest shelter.',
      StormRiskBand.severe =>
        'Forecast indicates severe weather risk. Stay indoors away from windows and power lines or evacuate early from flood/landslide zones. Keep emergency numbers ready.',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: bandStyle.color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.health_and_safety_rounded, color: bandStyle.color, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'SAFETY ACTIONS (${bandStyle.label})',
                  style: AppTypography.sectionLabel(bandStyle.color),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(guidance, style: AppTypography.body(c.textPrimary)),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _dialButton('DMC 117', '117', c.danger),
              _dialButton('Ambulance 1990', '1990', c.success),
              _dialButton('Police 119', '119', c.info),
              OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  SafeZonesModal.show(context);
                },
                icon: const Icon(Icons.location_city_rounded, size: 18),
                label: const Text('Nearest Shelters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dialButton(String label, String number, Color color) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, AppSpacing.minTouchTarget),
      ),
      onPressed: () {
        HapticFeedback.mediumImpact();
        EmergencyContactsService.dialNumber(number);
      },
      icon: const Icon(Icons.call_rounded, size: 16),
      label: Text(label),
    );
  }
}

class _SignalSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _SignalSparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) {
      final flatY = size.height * 0.5;
      canvas.drawLine(
        Offset(0, flatY),
        Offset(size.width, flatY),
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = 1.2,
      );
      return;
    }

    var minVal = values.first;
    var maxVal = values.first;
    for (final v in values) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    final range = (maxVal - minVal).abs() < 0.001 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final dx = size.width / (values.length - 1);
    for (var i = 0; i < values.length; i++) {
      final norm = (values[i] - minVal) / range;
      final x = i * dx;
      final y = size.height - norm * (size.height - 4) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SignalSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
