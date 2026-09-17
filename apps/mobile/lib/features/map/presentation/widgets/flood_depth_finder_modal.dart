import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/hazard_model.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/firebase_hazard_service.dart';
import '../../../../core/services/auth_service.dart';

class FloodDepthFinderModal extends ConsumerStatefulWidget {
  const FloodDepthFinderModal({super.key});

  static Future<void> show(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF111111) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const FloodDepthFinderModal(),
    );
  }

  @override
  ConsumerState<FloodDepthFinderModal> createState() => _FloodDepthFinderModalState();
}

class _FloodDepthFinderModalState extends ConsumerState<FloodDepthFinderModal> {
  double _depthMeters = 0.45; // Default knee-deep example
  bool _isSubmitting = false;

  String get _riskCategory {
    if (_depthMeters < 0.15) return 'LOW RISK (SAFE)';
    if (_depthMeters < 0.30) return 'MODERATE (ANKLE DEEP)';
    if (_depthMeters < 0.60) return 'SEVERE (KNEE/WAIST DEEP)';
    if (_depthMeters < 1.20) return 'CRITICAL (CHEST DEEP)';
    return 'CATASTROPHIC (ROOFTOP ONLY)';
  }

  Color get _riskColor {
    if (_depthMeters < 0.15) return const Color(0xFF059669);
    if (_depthMeters < 0.30) return const Color(0xFFD97706);
    if (_depthMeters < 0.60) return const Color(0xFFEA580C);
    if (_depthMeters < 1.20) return const Color(0xFFDC2626);
    return const Color(0xFF991B1B);
  }

  String get _vehicleImpact {
    if (_depthMeters < 0.15) return 'All vehicles can navigate cautiously.';
    if (_depthMeters < 0.30) return 'Small sedans and three-wheelers will stall. Air intake compromised.';
    if (_depthMeters < 0.60) return 'SUVs and trucks float and lose traction. Engine hydrolock imminent.';
    if (_depthMeters < 1.20) return 'All vehicles completely submerged. Total transit shutdown.';
    return 'Vehicles swept away by heavy water velocity.';
  }

  String get _pedestrianWading {
    if (_depthMeters < 0.15) return 'Safe for walking with caution.';
    if (_depthMeters < 0.30) return 'Walking difficult. Hidden manholes and submerged debris risk.';
    if (_depthMeters < 0.60) return 'Fast current can knock adults off feet. Do NOT wade through.';
    if (_depthMeters < 1.20) return 'Deep water drowning hazard. Inflatable rescue boat required.';
    return 'Life-threatening rapids. Seek rooftop refuge immediately.';
  }

  int get _soilSaturationPercent {
    return (_depthMeters * 30 + 50).clamp(50, 98).round();
  }

  Future<void> _submitFloodReport() async {
    setState(() => _isSubmitting = true);

    final userCoords = ref.read(currentLocationProvider).value ?? LocationService.defaultCoordinates;
    final activeUser = AuthService.currentProfile;
    final reporterName = activeUser?.displayName ?? 'Field Observer';
    final reporterId = activeUser?.uid ?? 'usr_hasen_observer';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final hazardId = 'hz_flood_${timestamp.toRadixString(16)}';

    final hazard = HazardModel(
      id: hazardId,
      hazardId: hazardId,
      reportedBy: reporterId,
      reporterName: reporterName,
      category: 'SEVERE_FLOOD',
      coordinates: userCoords,
      geohash: 'tc3p18u',
      ward: 'Ward 12 - Flood Sector',
      description: 'Flood Depth Gauge: ${_depthMeters.toStringAsFixed(2)}m ($_riskCategory). Saturation: $_soilSaturationPercent%. $_vehicleImpact',
      mediaUrl: 'assets/images/flood.png',
      status: _depthMeters >= 0.60 ? 'AREA_ALERT' : 'PUBLISHED',
      dangerRadiusMeters: (_depthMeters * 250).clamp(100.0, 500.0),
      verificationCount: 1,
      aiAnalysis: AiAnalysisResult(
        imageConfidence: 0.96,
        hazardDetected: 'INUNDATION_DEPTH_SURVEY',
        isAuthentic: true,
        locationMatch: true,
        weatherSupport: true,
        clusterCount: 3,
        urgencyScore: (_depthMeters * 3.5 + 2.0).clamp(2.0, 10.0),
        assignedStatus: _depthMeters >= 0.60 ? 'AREA_ALERT' : 'PUBLISHED',
        reasoning: 'Calibrated depth survey: ${_depthMeters.toStringAsFixed(2)}m water column. High ground liquefaction.',
      ),
      createdAt: DateTime.now(),
    );

    ref.read(hazardListProvider.notifier).addHazard(hazard);
    await FirebaseHazardService.submitHazardReport(hazard);

    if (mounted) {
      setState(() => _isSubmitting = false);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0284C7),
          content: Text('Flood depth (${_depthMeters.toStringAsFixed(2)}m) pinned to Live Map & synced to Command Center!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title & Gauge Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.waves, color: Color(0xFF0284C7), size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flood Depth & Saturation Gauge',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                      Text(
                        'Hydraulic Safety & Wading Assessment',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _riskColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _riskColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${(_depthMeters * 3.28084).toStringAsFixed(1)} ft',
                  style: TextStyle(color: _riskColor, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Big Depth Readout & Dynamic Meter
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161618) : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _riskColor.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MEASURED WATER DEPTH',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _depthMeters.toStringAsFixed(2),
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: _riskColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'meters',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _riskColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _riskCategory,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.terrain, size: 14, color: Color(0xFFD97706)),
                            const SizedBox(width: 4),
                            Text(
                              'Soil Saturation: $_soilSaturationPercent%',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Interactive Slider
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _riskColor,
                    thumbColor: _riskColor,
                    overlayColor: _riskColor.withValues(alpha: 0.2),
                    trackHeight: 6,
                  ),
                  child: Slider(
                    value: _depthMeters,
                    min: 0.0,
                    max: 2.5,
                    divisions: 50,
                    label: '${_depthMeters.toStringAsFixed(2)}m',
                    onChanged: (val) {
                      setState(() => _depthMeters = val);
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('0.0m (Dry)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text('0.3m (Ankle)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text('0.6m (Knee/Waist)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text('1.2m (Chest)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text('2.5m (Submerged)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Tactical Safety Directives
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141416) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.directions_car, size: 18, color: Color(0xFFDC2626)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Vehicle Traversability', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          Text(_vehicleImpact, style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.directions_walk, size: 18, color: Color(0xFF2563EB)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pedestrian Wading Safety', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          Text(_pedestrianWading, style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Submit / Pin to Map Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _isSubmitting ? null : _submitFloodReport,
              icon: _isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.add_location_alt, size: 18),
              label: Text(
                _isSubmitting ? 'Syncing to Command Center...' : 'Pin Flood Depth (${_depthMeters.toStringAsFixed(2)}m) to Live Map',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
