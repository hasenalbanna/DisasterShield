import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/models/hazard_model.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/image_compression_service.dart';
import '../../../voice_sos/presentation/widgets/falcon_voice_modal.dart';
import '../../../../core/theme/app_tokens.dart';
import '../widgets/live_weather_card.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/alert_banner.dart';
import '../widgets/command_grid.dart';
import '../widgets/radar_map_card.dart';
import '../widgets/telemetry_list.dart';
import '../widgets/home_shimmer_skeleton.dart';
import '../widgets/maplibre_hazard_map.dart';
import '../widgets/flood_depth_finder_modal.dart';
import '../widgets/evacuation_navigator_modal.dart';
import '../../../../core/services/firebase_hazard_service.dart';
import '../../../storm_watch/presentation/widgets/storm_watch_entry_card.dart';
import '../../../safety_game/safety_quest_entry_card.dart';

class LiveHazardMapScreen extends ConsumerStatefulWidget {
  const LiveHazardMapScreen({super.key});

  @override
  ConsumerState<LiveHazardMapScreen> createState() => _LiveHazardMapScreenState();
}

class _LiveHazardMapScreenState extends ConsumerState<LiveHazardMapScreen> {
  final MapController _mapController = MapController();
  final MapLibreHazardMapController _mapLibreCardController =
      MapLibreHazardMapController();
  final MapLibreHazardMapController _mapLibreFullController =
      MapLibreHazardMapController();
  String _selectedCategory = 'ALL';
  double _selectedRadiusKm = 5.0;
  bool _isTickerVisible = true;
  bool _isMapFullScreen = false;
  bool _hasDismissedVerification = false;
  bool _isRefreshing = false;
  double _demoWaterLevelMeters = 0.45;

  bool get _shouldUseMapLibre3D =>
      useMapLibre3D && ref.watch(useMapLibre3DProvider);

  void _moveActiveMap(double lat, double lng, {double zoom = 15.0}) {
    if (_shouldUseMapLibre3D) {
      final ctrl =
          _isMapFullScreen ? _mapLibreFullController : _mapLibreCardController;
      ctrl.moveTo(lat, lng, zoom: zoom, tilt: _isMapFullScreen ? 50.0 : 35.0);
    } else {
      _mapController.move(LatLng(lat, lng), zoom);
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    ref.invalidate(currentLocationProvider);
    ref.invalidate(liveWeatherProvider);
    await Future.delayed(const Duration(milliseconds: 450));
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  void _toggleRadius() {
    setState(() {
      if (_selectedRadiusKm == 1.0) {
        _selectedRadiusKm = 3.0;
      } else if (_selectedRadiusKm == 3.0) {
        _selectedRadiusKm = 5.0;
      } else if (_selectedRadiusKm == 5.0) {
        _selectedRadiusKm = 10.0;
      } else {
        _selectedRadiusKm = 1.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(currentLocationProvider);
    final allHazards = ref.watch(hazardListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userCoords = locationAsync.value ?? LocationService.defaultCoordinates;
    final userCenter = LatLng(userCoords.latitude, userCoords.longitude);

    // Auto-focus map if a coordinate was signaled by Incident Reporter
    ref.listen<GeoCoordinates?>(mapFocusCoordinateProvider, (prev, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _mapController.move(LatLng(next.latitude, next.longitude), 15.2);
          ref.read(mapFocusCoordinateProvider.notifier).setCoordinate(null);
        });
      }
    });

    // Filter by Category and Radius
    final filteredHazards = allHazards.where((h) {
      if (_selectedCategory != 'ALL' && h.category != _selectedCategory) {
        return false;
      }
      final distanceMeters = LocationService.distanceBetween(
        userCoords,
        h.coordinates,
      );
      return (distanceMeters / 1000) <= _selectedRadiusKm;
    }).toList();

    // Find closest critical threat for the top alert ticker
    HazardModel? closestHazard;
    double closestDistanceMeters = double.infinity;
    for (final h in allHazards) {
      if (h.status != 'RESOLVED_SAFE') {
        final dist = LocationService.distanceBetween(userCoords, h.coordinates);
        if (dist < closestDistanceMeters) {
          closestDistanceMeters = dist;
          closestHazard = h;
        }
      }
    }

    // 1. HOME SCREEN CARD VIEW (Default)
    if (!_isMapFullScreen) {
      return Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: _isRefreshing
              ? const HomeShimmerSkeleton()
              : RefreshIndicator(
                  onRefresh: _handleRefresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                      bottom: AppSpacing.bottomScrollPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Top Image Hero Carousel (full-bleed edge-to-edge + waterfall fade)
                        RepaintBoundary(
                          child: HeroCarousel(
                            onOpenReport: () =>
                                ref.read(bottomNavIndexProvider.notifier).setIndex(1),
                            onOpenSos: () =>
                                ref.read(bottomNavIndexProvider.notifier).setIndex(2),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenPadding,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 2. Proximity / Blocked-Road Alert Banner
                              if (_isTickerVisible && closestHazard != null) ...[
                                AlertBanner(
                                  hazard: closestHazard,
                                  distanceMeters: closestDistanceMeters,
                                  onFocus: () {
                                    setState(() => _isMapFullScreen = true);
                                    _mapController.move(
                                      LatLng(
                                        closestHazard!.coordinates.latitude,
                                        closestHazard.coordinates.longitude,
                                      ),
                                      15.5,
                                    );
                                  },
                                  onDismiss: () => setState(() => _isTickerVisible = false),
                                ),
                                const SizedBox(height: AppSpacing.sectionGap),
                              ],

                              // 2b. Neighbor Verification Prompt (if nearby unconfirmed hazard)
                              if (!_hasDismissedVerification &&
                                  closestHazard != null &&
                                  closestDistanceMeters <= 1500) ...[
                                _buildNeighborVerificationCard(
                                  closestHazard,
                                  closestDistanceMeters,
                                  isDark,
                                ),
                                const SizedBox(height: AppSpacing.sectionGap),
                              ],

                              // 3. Disaster Command Center (4x2 Grid = 8 uniform tiles)
                              RepaintBoundary(
                                child: CommandGrid(
                                  onExpandRadar: () => setState(() => _isMapFullScreen = true),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sectionGap),

                              // 4. Weather Card
                              const RepaintBoundary(
                                child: LiveWeatherCard(fullWidth: true),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // 4b. Storm Watch Terminal Entry Card
                              const RepaintBoundary(
                                child: StormWatchEntryCard(),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // 4c. Safety Quest Kids Game Entry Card
                              const RepaintBoundary(
                                child: SafetyQuestEntryCard(),
                              ),
                              const SizedBox(height: AppSpacing.sectionGap),

                              // 5. Live Threat Radar Map Card (height 220 + category chips)
                              RepaintBoundary(
                                child: RadarMapCard(
                                mapWidget: _shouldUseMapLibre3D
                                    ? MapLibreHazardMap(
                                        userCoords: userCoords,
                                        filteredHazards: filteredHazards,
                                        selectedRadiusKm: _selectedRadiusKm,
                                        isFullScreen: false,
                                        waterLevelMeters: _demoWaterLevelMeters,
                                        controller: _mapLibreCardController,
                                        onCardTap: () =>
                                            setState(() => _isMapFullScreen = true),
                                        onHazardTap: (h) =>
                                            _showHazardBottomSheet(context, h, userCoords),
                                      )
                                    : _buildFlutterMap(
                                        userCenter,
                                        filteredHazards,
                                        userCoords,
                                      ),
                                pinCount: filteredHazards.length,
                                selectedRadiusKm: _selectedRadiusKm,
                                selectedCategory: _selectedCategory,
                                userCenter: userCenter,
                                totalHazardsCount: allHazards.length,
                                onToggleFullScreen: () =>
                                    setState(() => _isMapFullScreen = true),
                                onToggleRadius: _toggleRadius,
                                onRecenter: () => _moveActiveMap(
                                  userCoords.latitude,
                                  userCoords.longitude,
                                  zoom: 14.5,
                                ),
                                onCategorySelected: (cat) =>
                                    setState(() => _selectedCategory = cat),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sectionGap),

                              // 6. Threat Telemetry & Falcon AI / Safe Haven equal-height cards
                              TelemetryList(
                                hazards: filteredHazards,
                                userCoords: userCoords,
                                selectedRadiusKm: _selectedRadiusKm,
                                onFocusHazard: (h) {
                                  setState(() => _isMapFullScreen = true);
                                  _mapController.move(
                                    LatLng(h.coordinates.latitude, h.coordinates.longitude),
                                    15.5,
                                  );
                                },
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

    // 2. FULLSCREEN INTERACTIVE MAP VIEW (when user clicks the map)
    return Scaffold(
      body: Stack(
        children: [
          // Fullscreen 3D MapLibre GL (or 2D flutter_map fallback)
          _shouldUseMapLibre3D
              ? MapLibreHazardMap(
                  userCoords: userCoords,
                  filteredHazards: filteredHazards,
                  selectedRadiusKm: _selectedRadiusKm,
                  isFullScreen: true,
                  waterLevelMeters: _demoWaterLevelMeters,
                  controller: _mapLibreFullController,
                  onHazardTap: (h) => _showHazardBottomSheet(context, h, userCoords),
                )
              : _buildFlutterMap(userCenter, filteredHazards, userCoords),

          // Top Action Header with Exit Fullscreen Pill
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => setState(() => _isMapFullScreen = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF111111).withValues(alpha: 0.94) : Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isDark ? const Color(0xFF333333) : const Color(0xFFE5E7EB)),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.close_fullscreen_rounded, size: 16, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 6),
                        const Text(
                          'Exit Full View',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                ),
                FloatingActionButton.small(
                  heroTag: 'fab_recenter_gps_fullscreen',
                  backgroundColor: isDark ? Colors.white : Colors.black,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  elevation: 3,
                  onPressed: () => _moveActiveMap(
                    userCoords.latitude,
                    userCoords.longitude,
                    zoom: 15.0,
                  ),
                  child: const Icon(Icons.my_location, size: 18),
                ),
              ],
            ),
          ),

          // Proximity Threat Ticker (if visible and below top bar)
          if (_isTickerVisible && closestHazard != null)
            Positioned(
              top: 60,
              left: 14,
              right: 14,
              child: _buildAlertTicker(closestHazard, closestDistanceMeters, isDark),
            ),

          // Category & Radius Floating Controller + Water Level Demo Slider at bottom: 92
          Positioned(
            bottom: 92,
            left: 14,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_shouldUseMapLibre3D) ...[
                  _buildWaterLevelSliderCard(isDark),
                  const SizedBox(height: 8),
                ],
                _buildCategoryController(allHazards, filteredHazards, userCenter, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterLevelSliderCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF12151E) : Colors.white).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.waves_rounded, color: Color(0xFF0284C7), size: 18),
          const SizedBox(width: 8),
          Text(
            'Water: ${_demoWaterLevelMeters.toStringAsFixed(2)}m',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              ),
              child: Slider(
                value: _demoWaterLevelMeters,
                min: 0.0,
                max: 2.0,
                divisions: 20,
                activeColor: const Color(0xFF2E7BFF),
                onChanged: (v) => setState(() => _demoWaterLevelMeters = v),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertTicker(HazardModel closestHazard, double closestDistanceMeters, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111111) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: closestDistanceMeters < 1000
              ? const Color(0xFFDC2626)
              : (isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
          width: closestDistanceMeters < 1000 ? 1.8 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      closestHazard.category.replaceAll('_', ' '),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${(closestDistanceMeters).toInt()}m away',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  closestHazard.ward,
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.near_me_outlined, size: 18),
            tooltip: 'Focus on Hazard',
            onPressed: () {
              setState(() => _isMapFullScreen = true);
              _mapController.move(
                LatLng(closestHazard.coordinates.latitude, closestHazard.coordinates.longitude),
                15.5,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () {
              setState(() {
                _isTickerVisible = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFlutterMap(LatLng userCenter, List<HazardModel> filteredHazards, GeoCoordinates userCoords) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: userCenter,
        initialZoom: 14.2,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.falcon.disastershield',
        ),

        // Danger Perimeter Radius Circles for each active hazard
        CircleLayer(
          circles: [
            // User Geofence Radar Circle
            CircleMarker(
              point: userCenter,
              color: const Color(0xFF2563EB).withOpacity(0.06),
              borderColor: const Color(0xFF2563EB).withOpacity(0.35),
              borderStrokeWidth: 1.5,
              useRadiusInMeter: true,
              radius: _selectedRadiusKm * 1000,
            ),

            // Individual Hazard Danger Zones (Red Zones & Flood Zones)
            ...filteredHazards.map((h) {
              final isResolved = h.status == 'RESOLVED_SAFE';
              final isFlood = h.category == 'SEVERE_FLOOD';
              final baseColor = isResolved
                  ? const Color(0xFF059669)
                  : (isFlood
                      ? const Color(0xFF0284C7) // Water Blue
                      : const Color(0xFFDC2626)); // Vivid Danger Red

              return CircleMarker(
                point: LatLng(h.coordinates.latitude, h.coordinates.longitude),
                color: baseColor.withOpacity(isFlood ? 0.32 : 0.22),
                borderColor: baseColor,
                borderStrokeWidth: isFlood ? 2.5 : 2.0,
                useRadiusInMeter: true,
                radius: h.dangerRadiusMeters,
              );
            }),
          ],
        ),

        // Hazard & User Markers Layer
        MarkerLayer(
          markers: [
            // User Location Pin with Human Face Avatar and Radar Pulse
            Marker(
              point: userCenter,
              width: 130,
              height: 64,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1),
                      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person, color: Colors.white, size: 9),
                        SizedBox(width: 3),
                        Text(
                          'YOU (Live)',
                          style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF10B981).withOpacity(0.25),
                          border: Border.all(color: const Color(0xFF10B981), width: 1.8),
                        ),
                      ),
                      const CircleAvatar(
                        radius: 13,
                        backgroundColor: Color(0xFF0F172A),
                        child: Icon(Icons.face_rounded, color: Color(0xFF10B981), size: 20),
                      ),
                    ],
                  ),
                ],
              ),
              ),
            ),

            // Active Peer / Relative Markers with Human Avatars
            Marker(
              point: LatLng(userCoords.latitude + 0.0035, userCoords.longitude - 0.0028),
              width: 96,
              height: 44,
              child: _buildPeerMarker('Sarah (Sister)', isFamily: true, isDark: Theme.of(context).brightness == Brightness.dark),
            ),
            Marker(
              point: LatLng(userCoords.latitude - 0.0042, userCoords.longitude + 0.0031),
              width: 96,
              height: 44,
              child: _buildPeerMarker('Dad (Father)', isFamily: true, isDark: Theme.of(context).brightness == Brightness.dark),
            ),
            Marker(
              point: LatLng(userCoords.latitude + 0.0021, userCoords.longitude + 0.0045),
              width: 96,
              height: 44,
              child: _buildPeerMarker('Kamal (Warden)', isFamily: false, isDark: Theme.of(context).brightness == Brightness.dark),
            ),

            // Active Hazard Markers with People In Zone Count Badges
            ...filteredHazards.map((h) {
              final pos = LatLng(h.coordinates.latitude, h.coordinates.longitude);
              final isFlood = h.category == 'SEVERE_FLOOD';
              final count = h.peopleAtRiskCount ?? (isFlood ? 38 : 22);
              final zoneColor = isFlood ? const Color(0xFF0284C7) : const Color(0xFFDC2626);
              final zoneLabel = isFlood ? '🌊 Flood Area' : '⚠️ Red Zone';

              return Marker(
                point: pos,
                width: 160,
                height: 64,
                child: GestureDetector(
                  onTap: () => _showHazardBottomSheet(context, h, userCoords),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: zoneColor,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 0.8),
                          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              zoneLabel,
                              style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '👥 $count',
                              style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      _buildHazardMarkerPin(h),
                    ],
                  ),
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildMapCard(LatLng userCenter, List<HazardModel> filteredHazards, GeoCoordinates userCoords, List<HazardModel> allHazards, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101014) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.08),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.07),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header: Title & Full View Expand Pill
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDC2626),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0xFFDC2626), blurRadius: 6, spreadRadius: 1),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'LIVE THREAT RADAR MAP',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${filteredHazards.length} pins',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _isMapFullScreen = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fullscreen_rounded,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Full View',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Interactive Map Card Viewport (height: 270)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 270,
              width: double.infinity,
              child: Stack(
                children: [
                  _buildFlutterMap(userCenter, filteredHazards, userCoords),

                  // Floating Hint: Tap to Expand Full View
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () => setState(() => _isMapFullScreen = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFF111111) : Colors.white).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark ? const Color(0xFF333333) : const Color(0xFFE5E7EB),
                          ),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.open_in_full_rounded, size: 12, color: isDark ? Colors.white70 : Colors.black87),
                            const SizedBox(width: 4),
                            Text(
                              'Tap for Fullscreen',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom Controls inside the map card: Radius Pill & Recenter GPS
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: _toggleRadius,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: (isDark ? const Color(0xFF111111) : Colors.white).withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isDark ? const Color(0xFF333333) : const Color(0xFFE5E7EB)),
                              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.radar, size: 12),
                                const SizedBox(width: 4),
                                Text(
                                  'Radius: ${_selectedRadiusKm.toInt()} km',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _mapController.move(userCenter, 14.5),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: (isDark ? const Color(0xFF111111) : Colors.white).withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                              border: Border.all(color: isDark ? const Color(0xFF333333) : const Color(0xFFE5E7EB)),
                              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                            ),
                            child: const Icon(Icons.my_location, size: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Filter Chips Row inside the card
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('ALL', 'All (${allHazards.length})'),
                  _buildFilterChip('SEVERE_FLOOD', 'Floods'),
                  _buildFilterChip('POWER_HAZARD', 'Power Lines'),
                  _buildFilterChip('BLOCKED_ROAD', 'Roads'),
                  _buildFilterChip('FALLEN_TREE', 'Trees'),
                  _buildFilterChip('LANDSLIDE', 'Landslides'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyHazardsSection(List<HazardModel> filteredHazards, GeoCoordinates userCoords, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'THREAT TELEMETRY IN PERIMETER',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            Text(
              '${filteredHazards.length} Detected',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: filteredHazards.isNotEmpty ? const Color(0xFFDC2626) : const Color(0xFF059669),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (filteredHazards.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF111114) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: Color(0xFF059669), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Perimeter Secure',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                      Text(
                        'Zero critical hazards within ${_selectedRadiusKm.toInt()} km radius.',
                        style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          ...filteredHazards.take(3).map((h) {
            final dist = LocationService.distanceBetween(userCoords, h.coordinates);
            final isCritical = h.category == 'SEVERE_FLOOD' || h.category == 'BLOCKED_ROAD';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111114) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isCritical
                      ? const Color(0xFFDC2626).withValues(alpha: 0.3)
                      : (isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                  width: isCritical ? 1.2 : 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (isCritical ? const Color(0xFFDC2626) : const Color(0xFF2563EB)).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isCritical ? Icons.warning_rounded : Icons.info_outline,
                      color: isCritical ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              h.category.replaceAll('_', ' '),
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: (isCritical ? const Color(0xFFDC2626) : const Color(0xFF2563EB)).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${dist.toInt()}m',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isCritical ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          h.ward,
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() => _isMapFullScreen = true);
                      _mapController.move(LatLng(h.coordinates.latitude, h.coordinates.longitude), 15.5);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF202026) : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.near_me_outlined, size: 12),
                          SizedBox(width: 3),
                          Text('Focus', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPeerMarker(String name, {required bool isFamily, required bool isDark}) {
    final color = isFamily ? const Color(0xFF059669) : const Color(0xFF2563EB);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161618) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color, width: 1.2),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isFamily ? Icons.favorite : Icons.shield, size: 8, color: color),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  name,
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.location_on, size: 16, color: color),
      ],
    );
  }

  Widget _buildNeighborVerificationCard(HazardModel hazard, double distanceMeters, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16161A) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD97706), width: 1.2),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Color(0xFFD97706),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.rate_review, color: Colors.white, size: 14),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'CROWDSOURCED CITIZEN VERIFICATION',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Color(0xFFB45309)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => setState(() => _hasDismissedVerification = true),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Hazard reported ~${distanceMeters.toInt()}m away: ${hazard.category.replaceAll('_', ' ')} (${hazard.ward}). Can you confirm this situation?',
            style: TextStyle(fontSize: 11, height: 1.3, color: isDark ? Colors.white70 : Colors.black87),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.thumb_up, size: 14),
                  label: const Text('Confirm (YES)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () {
                    ref.read(hazardListProvider.notifier).verifyHazard(hazard.hazardId);
                    FirebaseHazardService.verifyHazard(hazard.hazardId, true);
                    setState(() => _hasDismissedVerification = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF059669),
                        content: Text('Crowdsourced verification confirmed! Synced to Web Admin Command Center.'),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.thumb_down, size: 14),
                  label: const Text('False Alarm (NO)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () {
                    FirebaseHazardService.verifyHazard(hazard.hazardId, false);
                    setState(() => _hasDismissedVerification = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reported as false alarm. Municipal triage team notified.')),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTacticalGrid(BuildContext context, bool isDark) {
    return Row(
      children: [
        // Falcon AI Voice Control
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => FalconVoiceModal.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111114) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.18) : Colors.black.withOpacity(0.12),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.35 : 0.06), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.mic, color: Color(0xFFDC2626), size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Falcon AI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                        Text('Voice Control', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Flood Depth Finder
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => FloodDepthFinderModal.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111114) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.18) : Colors.black.withOpacity(0.12),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.35 : 0.06), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.waves, color: Color(0xFF0284C7), size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Flood Depth', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                        Text('Soil Gauge', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Evacuation Route Navigator
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => EvacuationNavigatorModal.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111114) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFF10B981).withOpacity(0.4) : const Color(0xFF059669).withOpacity(0.3),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.35 : 0.06), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.alt_route_rounded, color: Color(0xFF10B981), size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Safe Haven', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                        Text('Evacuation', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryController(List<HazardModel> allHazards, List<HazardModel> filteredHazards, LatLng userCenter, bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Radar Pill
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: _toggleRadius,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF111111) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.radar, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Radius: ${_selectedRadiusKm.toInt()} km (${filteredHazards.length} pins)',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),

            // Quick Voice, Flood Depth and GPS FABs
            Row(
              children: [
                FloatingActionButton.small(
                  heroTag: 'fab_falcon_voice',
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  tooltip: 'Hey Falcon Voice AI',
                  onPressed: () => FalconVoiceModal.show(context),
                  child: const Icon(Icons.mic, size: 18),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  heroTag: 'fab_flood_depth_map',
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  tooltip: 'Flood Depth Gauge',
                  onPressed: () => FloodDepthFinderModal.show(context),
                  child: const Icon(Icons.waves, size: 18),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  heroTag: 'fab_recenter_gps',
                  backgroundColor: isDark ? Colors.white : Colors.black,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  elevation: 2,
                  onPressed: () {
                    _mapController.move(userCenter, 14.5);
                  },
                  child: const Icon(Icons.my_location, size: 18),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('ALL', 'All (${allHazards.length})'),
              _buildFilterChip('SEVERE_FLOOD', 'Floods'),
              _buildFilterChip('POWER_HAZARD', 'Power Lines'),
              _buildFilterChip('BLOCKED_ROAD', 'Roads'),
              _buildFilterChip('FALLEN_TREE', 'Trees'),
              _buildFilterChip('LANDSLIDE', 'Landslides'),
              _buildFilterChip('STRUCTURE_DAMAGE', 'Structural'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHazardMarkerPin(HazardModel h) {
    Color markerColor = const Color(0xFF2563EB);
    IconData iconData = Icons.warning_rounded;

    if (h.status == 'RESOLVED_SAFE') {
      markerColor = const Color(0xFF059669);
      iconData = Icons.check;
    } else if (h.category == 'SEVERE_FLOOD') {
      markerColor = const Color(0xFF0284C7);
      iconData = Icons.waves;
    } else if (h.category == 'POWER_HAZARD') {
      markerColor = const Color(0xFFD97706);
      iconData = Icons.bolt;
    } else if (h.category == 'BLOCKED_ROAD') {
      markerColor = const Color(0xFFDC2626);
      iconData = Icons.block;
    } else if (h.category == 'FALLEN_TREE') {
      markerColor = const Color(0xFF059669);
      iconData = Icons.park;
    } else if (h.category == 'LANDSLIDE') {
      markerColor = const Color(0xFFB45309);
      iconData = Icons.landscape;
    } else if (h.category == 'STRUCTURE_DAMAGE') {
      markerColor = const Color(0xFF7C3AED);
      iconData = Icons.domain;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: markerColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: markerColor.withValues(alpha: 0.45),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(iconData, color: Colors.white, size: 20),
        ),
        if (h.verificationCount > 1)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${h.verificationCount}',
                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterChip(String categoryKey, String label) {
    final isSelected = _selectedCategory == categoryKey;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        selected: isSelected,
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected
              ? (isDark ? Colors.black : Colors.white)
              : (isDark ? Colors.white : Colors.black),
        ),
        selectedColor: isDark ? Colors.white : Colors.black,
        backgroundColor: isDark ? const Color(0xFF111111) : Colors.white,
        side: BorderSide(
          color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB),
        ),
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _selectedCategory = categoryKey;
            });
          }
        },
      ),
    );
  }

  void _showHazardBottomSheet(
    BuildContext context,
    HazardModel hazard,
    GeoCoordinates userCoords,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distanceMeters = LocationService.distanceBetween(
      userCoords,
      hazard.coordinates,
    );
    final distanceKm = (distanceMeters / 1000).toStringAsFixed(2);
    final urgency = hazard.aiAnalysis?.urgencyScore ?? 7.5;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF111111) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final currentHazard = ref.watch(hazardListProvider).firstWhere(
                  (h) => h.hazardId == hazard.hazardId,
                  orElse: () => hazard,
                );

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header with Category & Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentHazard.category.replaceAll('_', ' '),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              currentHazard.ward,
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: currentHazard.status == 'RESOLVED_SAFE'
                              ? const Color(0xFF059669).withValues(alpha: 0.15)
                              : const Color(0xFFDC2626).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          currentHazard.status.replaceAll('_', ' '),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: currentHazard.status == 'RESOLVED_SAFE' ? const Color(0xFF059669) : const Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Metrics Cards
                  Row(
                    children: [
                      _buildMetricTile(
                        label: 'AI URGENCY',
                        value: '${urgency.toStringAsFixed(1)} / 10',
                        color: urgency > 7.5 ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      _buildMetricTile(
                        label: 'DISTANCE',
                        value: '$distanceKm km',
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      _buildMetricTile(
                        label: 'VERIFICATIONS',
                        value: '${currentHazard.verificationCount} citizens',
                        color: const Color(0xFF059669),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Evidence Photo (Base64 Database or Remote)
                  if (currentHazard.mediaUrl.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: ImageCompressionService.buildEvidenceWidget(
                          currentHazard.mediaUrl,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Description / AI Reasoning
                  if (currentHazard.description != null && currentHazard.description!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '"${currentHazard.description}"',
                        style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                      ),
                    ),

                  // AI Analysis Note Box
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF2563EB)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            currentHazard.aiAnalysis?.reasoning ?? 'Satellite telemetry & on-device optical verification active.',
                            style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Action Buttons: Confirm Hazard vs Safe Route
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ref.read(hazardListProvider.notifier).verifyHazard(currentHazard.hazardId);
                            setSheetState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Verification registered! Thank you for crowdsourcing accuracy.')),
                            );
                          },
                          icon: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                          label: Text('Confirm (${currentHazard.verificationCount})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            ref.read(hazardListProvider.notifier).resolveHazard(currentHazard.hazardId);
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Hazard marked as cleared / safe.')),
                            );
                          },
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Mark Safe', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          color: color.withValues(alpha: 0.08),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
