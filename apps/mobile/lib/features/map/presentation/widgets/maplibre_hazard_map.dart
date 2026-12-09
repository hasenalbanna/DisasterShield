import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import '../../../../core/models/hazard_model.dart';
import '../../../../core/services/location_service.dart';

/// Single feature flag to toggle between 3D MapLibre GL and 2D flutter_map fallback.
const bool useMapLibre3D = true;

class MapLibreHazardMapController {
  ml.MapLibreMapController? _controller;

  void _attach(ml.MapLibreMapController controller) {
    _controller = controller;
  }

  void _detach() {
    _controller = null;
  }

  Future<void> moveTo(
    double latitude,
    double longitude, {
    double zoom = 15.0,
    double tilt = 50.0,
  }) async {
    final c = _controller;
    if (c == null) return;
    await c.animateCamera(
      ml.CameraUpdate.newCameraPosition(
        ml.CameraPosition(
          target: ml.LatLng(latitude, longitude),
          zoom: zoom,
          tilt: tilt,
        ),
      ),
    );
  }
}

class MapLibreHazardMap extends StatefulWidget {
  final GeoCoordinates userCoords;
  final List<HazardModel> filteredHazards;
  final double selectedRadiusKm;
  final bool isFullScreen;
  final double waterLevelMeters;
  final MapLibreHazardMapController? controller;
  final ValueChanged<HazardModel>? onHazardTap;
  final VoidCallback? onCardTap;

  const MapLibreHazardMap({
    super.key,
    required this.userCoords,
    required this.filteredHazards,
    required this.selectedRadiusKm,
    required this.isFullScreen,
    this.waterLevelMeters = 0.45,
    this.controller,
    this.onHazardTap,
    this.onCardTap,
  });

  @override
  State<MapLibreHazardMap> createState() => _MapLibreHazardMapState();
}

class _MapLibreHazardMapState extends State<MapLibreHazardMap> {
  static const String _openFreeMapLightStyle = 'https://tiles.openfreemap.org/styles/liberty';
  static const String _openFreeMapDarkStyle = 'https://tiles.openfreemap.org/styles/dark';

  static const String _buildingsLayerId = 'ds-buildings-3d';

  static const String _radiusSourceId = 'ds-radius-source';
  static const String _radiusFillLayerId = 'ds-radius-fill';
  static const String _radiusLineLayerId = 'ds-radius-line';

  static const String _floodSourceId = 'ds-flood-source';
  static const String _floodExtrusionLayerId = 'ds-flood-water-3d';
  static const String _floodShimmerLayerId = 'ds-flood-shimmer';

  static const String _landslideSourceId = 'ds-landslide-source';
  static const String _landslideExtrusionLayerId = 'ds-landslide-3d';

  static const String _otherHazardsSourceId = 'ds-other-hazards-source';
  static const String _otherHazardsFillLayerId = 'ds-other-hazards-fill';
  static const String _otherHazardsLineLayerId = 'ds-other-hazards-line';

  static const String _pinsSourceId = 'ds-pins-source';
  static const String _pinsCircleLayerId = 'ds-pins-circle';
  static const String _pinsLabelLayerId = 'ds-pins-label';

  ml.MapLibreMapController? _mapController;
  bool _styleLoaded = false;

  // Water rise + shimmer animation state (updates ~16 times/sec, never every frame)
  Timer? _riseTimer;
  Timer? _shimmerTimer;
  double _animatedWaterFactor = 0.0;
  double _targetWaterLevel = 0.45;
  double _currentDisplayWaterLevel = 0.0;
  double _shimmerPhase = 0.0;

  @override
  void initState() {
    super.initState();
    _targetWaterLevel = widget.waterLevelMeters;
  }

  @override
  void didUpdateWidget(covariant MapLibreHazardMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_styleLoaded) return;

    if (oldWidget.selectedRadiusKm != widget.selectedRadiusKm ||
        oldWidget.userCoords.latitude != widget.userCoords.latitude ||
        oldWidget.userCoords.longitude != widget.userCoords.longitude) {
      _updateRadiusGeoJson();
      _updatePinsGeoJson();
    }

    if (oldWidget.filteredHazards != widget.filteredHazards) {
      _updateAllHazardLayers();
      _updatePinsGeoJson();
    }

    if ((oldWidget.waterLevelMeters - widget.waterLevelMeters).abs() > 0.005) {
      _targetWaterLevel = widget.waterLevelMeters;
      _startWaterRiseAnimation(fromZero: false);
    }
  }

  @override
  void dispose() {
    _riseTimer?.cancel();
    _shimmerTimer?.cancel();
    widget.controller?._detach();
    super.dispose();
  }

  void _onMapCreated(ml.MapLibreMapController controller) {
    _mapController = controller;
    widget.controller?._attach(controller);
  }

  Future<void> _onStyleLoaded() async {
    final c = _mapController;
    if (c == null || !mounted) return;
    _styleLoaded = true;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    try {
      // 1. 3D buildings in adaptive slate so blue flood water & amber landslides stand out
      await c.addFillExtrusionLayer(
        'openmaptiles',
        _buildingsLayerId,
        ml.FillExtrusionLayerProperties(
          fillExtrusionColor: isDark ? '#243044' : '#E2E8F0',
          fillExtrusionOpacity: isDark ? 0.85 : 0.78,
          fillExtrusionHeight: ['get', 'render_height'],
          fillExtrusionBase: ['get', 'render_min_height'],
        ),
        sourceLayer: 'building',
        minzoom: 13.0,
      );
    } catch (e) {
      debugPrint('MapLibre 3D buildings layer note: $e');
    }

    try {
      // 2. Geofence radius ring
      await c.addGeoJsonSource(_radiusSourceId, _buildRadiusGeoJson());
      await c.addFillLayer(
        _radiusSourceId,
        _radiusFillLayerId,
        ml.FillLayerProperties(
          fillColor: isDark ? '#38BDF8' : '#2563EB',
          fillOpacity: isDark ? 0.08 : 0.05,
        ),
      );
      await c.addLineLayer(
        _radiusSourceId,
        _radiusLineLayerId,
        ml.LineLayerProperties(
          lineColor: isDark ? '#38BDF8' : '#2563EB',
          lineOpacity: isDark ? 0.55 : 0.38,
          lineWidth: 1.5,
        ),
      );

      // 3. Other hazard danger perimeters (Power, Blocked Road, Fallen Tree)
      await c.addGeoJsonSource(_otherHazardsSourceId, _buildOtherHazardsGeoJson());
      await c.addFillLayer(
        _otherHazardsSourceId,
        _otherHazardsFillLayerId,
        const ml.FillLayerProperties(
          fillColor: ['get', 'color'],
          fillOpacity: 0.24,
        ),
      );
      await c.addLineLayer(
        _otherHazardsSourceId,
        _otherHazardsLineLayerId,
        const ml.LineLayerProperties(
          lineColor: ['get', 'color'],
          lineOpacity: 0.85,
          lineWidth: 2.0,
        ),
      );

      // 4. 3D Landslide mud/earth-slip extrusion layer
      await c.addGeoJsonSource(_landslideSourceId, _buildLandslideGeoJson());
      await c.addFillExtrusionLayer(
        _landslideSourceId,
        _landslideExtrusionLayerId,
        const ml.FillExtrusionLayerProperties(
          fillExtrusionColor: '#B45309',
          fillExtrusionOpacity: 0.68,
          fillExtrusionHeight: ['get', 'height'],
          fillExtrusionBase: 0.0,
        ),
      );

      // 5. 3D Flood Water extrusion + pulsing shimmer fill layer
      await c.addGeoJsonSource(_floodSourceId, _buildFloodWaterGeoJson());
      await c.addFillExtrusionLayer(
        _floodSourceId,
        _floodExtrusionLayerId,
        const ml.FillExtrusionLayerProperties(
          fillExtrusionColor: '#2E7BFF',
          fillExtrusionOpacity: 0.65,
          fillExtrusionHeight: ['get', 'height'],
          fillExtrusionBase: 0.0,
        ),
      );
      await c.addFillLayer(
        _floodSourceId,
        _floodShimmerLayerId,
        const ml.FillLayerProperties(
          fillColor: '#60A5FA',
          fillOpacity: 0.25,
        ),
      );

      // 6. Peer + User + Hazard pins (circles + text labels)
      await c.addGeoJsonSource(_pinsSourceId, _buildPinsGeoJson());
      await c.addCircleLayer(
        _pinsSourceId,
        _pinsCircleLayerId,
        const ml.CircleLayerProperties(
          circleRadius: ['get', 'radius'],
          circleColor: ['get', 'color'],
          circleStrokeWidth: 2.0,
          circleStrokeColor: '#FFFFFF',
        ),
      );
      await c.addSymbolLayer(
        _pinsSourceId,
        _pinsLabelLayerId,
        const ml.SymbolLayerProperties(
          textField: ['get', 'label'],
          textSize: 11.0,
          textColor: '#FFFFFF',
          textHaloColor: '#0F172A',
          textHaloWidth: 1.5,
          textOffset: [0.0, -1.7],
          textAllowOverlap: true,
        ),
      );

      _startWaterRiseAnimation(fromZero: widget.isFullScreen);
      if (widget.isFullScreen) {
        _startShimmerAnimation();
      }
    } catch (e) {
      debugPrint('MapLibre layers setup error: $e');
    }
  }

  /// Animates flood water rising smoothly over ~1.4s at ~10 updates/sec (static in Card View)
  void _startWaterRiseAnimation({required bool fromZero}) {
    _riseTimer?.cancel();
    if (!widget.isFullScreen) {
      _currentDisplayWaterLevel = _targetWaterLevel;
      _animatedWaterFactor = 1.0;
      _updateFloodGeoJson();
      return;
    }

    final startLevel = fromZero ? 0.0 : _currentDisplayWaterLevel;
    if (fromZero) {
      _animatedWaterFactor = 0.0;
    }

    const totalSteps = 14; // ~1.4 seconds at 100ms interval (10 Hz)
    var step = 0;

    _riseTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || !_styleLoaded) {
        timer.cancel();
        return;
      }
      step++;
      final t = (step / totalSteps).clamp(0.0, 1.0);
      final eased = 1.0 - math.pow(1.0 - t, 3).toDouble();
      _currentDisplayWaterLevel =
          startLevel + (_targetWaterLevel - startLevel) * eased;
      _animatedWaterFactor = eased;
      _updateFloodGeoJson();

      if (step >= totalSteps) {
        _currentDisplayWaterLevel = _targetWaterLevel;
        _animatedWaterFactor = 1.0;
        timer.cancel();
      }
    });
  }

  /// Subtle pulsing shimmer opacity on the top water fill layer (Full View only, ~6 Hz)
  void _startShimmerAnimation() {
    _shimmerTimer?.cancel();
    if (!widget.isFullScreen) return;
    _shimmerTimer = Timer.periodic(const Duration(milliseconds: 160), (_) async {
      final c = _mapController;
      if (!mounted || !_styleLoaded || c == null) return;
      _shimmerPhase += 0.14;
      final opacity = 0.20 + 0.14 * ((math.sin(_shimmerPhase) + 1) / 2);
      try {
        await c.setLayerProperties(
          _floodShimmerLayerId,
          ml.FillLayerProperties(fillOpacity: opacity),
        );
      } catch (_) {}
    });
  }

  Future<void> _updateRadiusGeoJson() async {
    final c = _mapController;
    if (c == null || !_styleLoaded) return;
    try {
      await c.setGeoJsonSource(_radiusSourceId, _buildRadiusGeoJson());
    } catch (_) {}
  }

  Future<void> _updateFloodGeoJson() async {
    final c = _mapController;
    if (c == null || !_styleLoaded) return;
    try {
      await c.setGeoJsonSource(_floodSourceId, _buildFloodWaterGeoJson());
    } catch (_) {}
  }

  Future<void> _updateAllHazardLayers() async {
    final c = _mapController;
    if (c == null || !_styleLoaded) return;
    try {
      await c.setGeoJsonSource(_floodSourceId, _buildFloodWaterGeoJson());
      await c.setGeoJsonSource(_landslideSourceId, _buildLandslideGeoJson());
      await c.setGeoJsonSource(_otherHazardsSourceId, _buildOtherHazardsGeoJson());
    } catch (_) {}
  }

  Future<void> _updatePinsGeoJson() async {
    final c = _mapController;
    if (c == null || !_styleLoaded) return;
    try {
      await c.setGeoJsonSource(_pinsSourceId, _buildPinsGeoJson());
    } catch (_) {}
  }

  Map<String, dynamic> _buildRadiusGeoJson() {
    final ring = _organicPolygonRing(
      widget.userCoords.latitude,
      widget.userCoords.longitude,
      widget.selectedRadiusKm * 1000,
      vertices: 48,
      irregularity: 0.0,
      seed: 1,
    );
    return {
      'type': 'FeatureCollection',
      'features': [
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Polygon',
            'coordinates': [ring],
          },
          'properties': {'radiusKm': widget.selectedRadiusKm},
        },
      ],
    };
  }

  /// Generates 40-vertex irregular organic flood polygons with extruded water depth
  Map<String, dynamic> _buildFloodWaterGeoJson() {
    final floods = widget.filteredHazards
        .where((h) => h.category == 'SEVERE_FLOOD' && h.status != 'RESOLVED_SAFE')
        .toList();

    final visualHeightMeters = (_currentDisplayWaterLevel * 10.0).clamp(0.2, 22.0);
    final features = floods.map((h) {
      final ring = _organicPolygonRing(
        h.coordinates.latitude,
        h.coordinates.longitude,
        h.dangerRadiusMeters,
        vertices: 40,
        irregularity: 0.18,
        seed: h.hazardId.hashCode,
      );
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Polygon',
          'coordinates': [ring],
        },
        'properties': {
          'hazardId': h.hazardId,
          'height': visualHeightMeters,
          'depthMeters': _currentDisplayWaterLevel,
        },
      };
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  /// Generates 36-vertex 3D mud/earth-slip polygons for LANDSLIDE hazards
  Map<String, dynamic> _buildLandslideGeoJson() {
    final slides = widget.filteredHazards
        .where((h) => h.category == 'LANDSLIDE' && h.status != 'RESOLVED_SAFE')
        .toList();

    final features = slides.map((h) {
      final ring = _organicPolygonRing(
        h.coordinates.latitude,
        h.coordinates.longitude,
        h.dangerRadiusMeters,
        vertices: 36,
        irregularity: 0.22,
        seed: h.hazardId.hashCode,
      );
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Polygon',
          'coordinates': [ring],
        },
        'properties': {
          'hazardId': h.hazardId,
          'height': 3.8 * (_animatedWaterFactor > 0 ? 1.0 : 0.6),
        },
      };
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  /// Generates danger perimeter rings for Power, Blocked Road, Fallen Tree, etc.
  Map<String, dynamic> _buildOtherHazardsGeoJson() {
    final others = widget.filteredHazards.where(
      (h) =>
          (h.category != 'SEVERE_FLOOD' && h.category != 'LANDSLIDE') ||
          h.status == 'RESOLVED_SAFE',
    );

    final features = others.map((h) {
      final isResolved = h.status == 'RESOLVED_SAFE';
      final colorHex = isResolved ? '#059669' : '#DC2626';
      final ring = _organicPolygonRing(
        h.coordinates.latitude,
        h.coordinates.longitude,
        h.dangerRadiusMeters,
        vertices: 36,
        irregularity: 0.04,
        seed: h.hazardId.hashCode,
      );
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Polygon',
          'coordinates': [ring],
        },
        'properties': {
          'hazardId': h.hazardId,
          'color': colorHex,
        },
      };
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  /// Builds User + Peer (Kamal, Dad, Sarah) + Hazard pin markers
  Map<String, dynamic> _buildPinsGeoJson() {
    final features = <Map<String, dynamic>>[
      // User live pin
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [widget.userCoords.longitude, widget.userCoords.latitude],
        },
        'properties': {
          'kind': 'user',
          'label': 'YOU (Live)',
          'color': '#10B981',
          'radius': 9.0,
        },
      },
      // Peer & Family pins
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [
            widget.userCoords.longitude - 0.0028,
            widget.userCoords.latitude + 0.0035,
          ],
        },
        'properties': {
          'kind': 'peer',
          'label': 'Sarah (Sister)',
          'color': '#059669',
          'radius': 7.5,
        },
      },
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [
            widget.userCoords.longitude + 0.0031,
            widget.userCoords.latitude - 0.0042,
          ],
        },
        'properties': {
          'kind': 'peer',
          'label': 'Dad (Father)',
          'color': '#059669',
          'radius': 7.5,
        },
      },
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [
            widget.userCoords.longitude + 0.0045,
            widget.userCoords.latitude + 0.0021,
          ],
        },
        'properties': {
          'kind': 'peer',
          'label': 'Kamal (Warden)',
          'color': '#2563EB',
          'radius': 7.5,
        },
      },
      // Filtered Hazard Pins
      ...widget.filteredHazards.map((h) {
        final color = _hazardPinColor(h);
        final prefix = _hazardEmoji(h.category);
        return {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [h.coordinates.longitude, h.coordinates.latitude],
          },
          'properties': {
            'kind': 'hazard',
            'hazardId': h.hazardId,
            'label': '$prefix ${h.category.replaceAll('_', ' ')}',
            'color': color,
            'radius': 9.0,
          },
        };
      }),
    ];

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  String _hazardPinColor(HazardModel h) {
    if (h.status == 'RESOLVED_SAFE') return '#059669';
    switch (h.category) {
      case 'SEVERE_FLOOD':
        return '#0284C7';
      case 'POWER_HAZARD':
        return '#D97706';
      case 'LANDSLIDE':
        return '#B45309';
      default:
        return '#DC2626';
    }
  }

  String _hazardEmoji(String category) {
    switch (category) {
      case 'SEVERE_FLOOD':
        return '🌊';
      case 'POWER_HAZARD':
        return '⚡';
      case 'LANDSLIDE':
        return '⛰️';
      case 'FALLEN_TREE':
        return '🌳';
      case 'BLOCKED_ROAD':
        return '🚧';
      default:
        return '⚠️';
    }
  }

  /// Generates 36-48 vertex polygon ring with optional organic edge noise
  List<List<double>> _organicPolygonRing(
    double lat,
    double lng,
    double radiusMeters, {
    int vertices = 40,
    double irregularity = 0.16,
    required int seed,
  }) {
    const earthRadius = 6378137.0;
    final latRad = lat * math.pi / 180.0;
    final coords = <List<double>>[];

    for (var i = 0; i <= vertices; i++) {
      final idx = i % vertices;
      final angle = (2 * math.pi * idx) / vertices;
      final wave = irregularity == 0.0
          ? 1.0
          : 1.0 +
              irregularity *
                  math.sin(angle * 3 + seed * 0.7) *
                  0.6 +
              (irregularity * 0.4) * math.cos(angle * 5 - seed * 1.3);
      final r = radiusMeters * wave;
      final dLat = (r * math.cos(angle)) / earthRadius;
      final dLng = (r * math.sin(angle)) / (earthRadius * math.cos(latRad));
      coords.add([
        lng + dLng * 180.0 / math.pi,
        lat + dLat * 180.0 / math.pi,
      ]);
    }
    return coords;
  }

  void _handleMapClick(ml.LatLng tappedLatLng) {
    if (!widget.isFullScreen) {
      widget.onCardTap?.call();
      return;
    }
    if (widget.onHazardTap == null || widget.filteredHazards.isEmpty) return;

    final tapCoord = GeoCoordinates(
      latitude: tappedLatLng.latitude,
      longitude: tappedLatLng.longitude,
    );

    HazardModel? nearest;
    double nearestDist = double.infinity;
    for (final h in widget.filteredHazards) {
      final d = LocationService.distanceBetween(tapCoord, h.coordinates);
      if (d < nearestDist) {
        nearestDist = d;
        nearest = h;
      }
    }

    // Open details if user tapped within the hazard's zone or 120m of its pin
    if (nearest != null &&
        nearestDist <= math.max(120.0, nearest.dangerRadiusMeters)) {
      widget.onHazardTap!(nearest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final target = ml.LatLng(
      widget.userCoords.latitude,
      widget.userCoords.longitude,
    );

    return ml.MapLibreMap(
      key: ValueKey('maplibre_${isDark ? 'dark' : 'light'}_${widget.isFullScreen}'),
      styleString: isDark ? _openFreeMapDarkStyle : _openFreeMapLightStyle,
      initialCameraPosition: ml.CameraPosition(
        target: target,
        zoom: widget.isFullScreen ? 15.0 : 14.2,
        tilt: widget.isFullScreen ? 50.0 : 35.0,
      ),
      onMapCreated: _onMapCreated,
      onStyleLoadedCallback: _onStyleLoaded,
      onMapClick: (_, latLng) => _handleMapClick(latLng),
      compassEnabled: widget.isFullScreen,
      tiltGesturesEnabled: widget.isFullScreen,
      rotateGesturesEnabled: widget.isFullScreen,
      scrollGesturesEnabled: widget.isFullScreen,
      zoomGesturesEnabled: widget.isFullScreen,
      doubleClickZoomEnabled: widget.isFullScreen,
      dragEnabled: widget.isFullScreen,
      myLocationEnabled: false,
      logoEnabled: false,
    );
  }
}
