import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import '../../../../core/models/hazard_model.dart';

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
  final MapLibreHazardMapController? controller;
  final ValueChanged<HazardModel>? onHazardTap;
  final VoidCallback? onCardTap;

  const MapLibreHazardMap({
    super.key,
    required this.userCoords,
    required this.filteredHazards,
    required this.selectedRadiusKm,
    required this.isFullScreen,
    this.controller,
    this.onHazardTap,
    this.onCardTap,
  });

  @override
  State<MapLibreHazardMap> createState() => _MapLibreHazardMapState();
}

class _MapLibreHazardMapState extends State<MapLibreHazardMap> {
  static const String _openFreeMapStyle = 'https://tiles.openfreemap.org/styles/liberty';
  static const String _radiusSourceId = 'ds-radius-source';
  static const String _radiusFillLayerId = 'ds-radius-fill';
  static const String _radiusLineLayerId = 'ds-radius-line';
  static const String _buildingsLayerId = 'ds-buildings-3d';

  ml.MapLibreMapController? _mapController;
  bool _styleLoaded = false;

  @override
  void didUpdateWidget(covariant MapLibreHazardMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleLoaded &&
        (oldWidget.selectedRadiusKm != widget.selectedRadiusKm ||
            oldWidget.userCoords.latitude != widget.userCoords.latitude ||
            oldWidget.userCoords.longitude != widget.userCoords.longitude)) {
      _updateRadiusGeoJson();
    }
  }

  @override
  void dispose() {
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

    try {
      // 1. Add 3D building extrusion layer from OpenFreeMap vector source
      await c.addFillExtrusionLayer(
        'openmaptiles',
        _buildingsLayerId,
        const ml.FillExtrusionLayerProperties(
          fillExtrusionColor: '#E2E8F0',
          fillExtrusionOpacity: 0.78,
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
      // 2. Add geofence radius GeoJSON source + fill/line layers
      await c.addGeoJsonSource(_radiusSourceId, _buildRadiusGeoJson());
      await c.addFillLayer(
        _radiusSourceId,
        _radiusFillLayerId,
        const ml.FillLayerProperties(
          fillColor: '#2563EB',
          fillOpacity: 0.06,
        ),
      );
      await c.addLineLayer(
        _radiusSourceId,
        _radiusLineLayerId,
        const ml.LineLayerProperties(
          lineColor: '#2563EB',
          lineOpacity: 0.4,
          lineWidth: 1.5,
        ),
      );
    } catch (e) {
      debugPrint('MapLibre radius layer note: $e');
    }
  }

  Future<void> _updateRadiusGeoJson() async {
    final c = _mapController;
    if (c == null || !_styleLoaded) return;
    try {
      await c.setGeoJsonSource(_radiusSourceId, _buildRadiusGeoJson());
    } catch (e) {
      debugPrint('MapLibre radius update error: $e');
    }
  }

  Map<String, dynamic> _buildRadiusGeoJson() {
    final ring = _circleRing(
      widget.userCoords.latitude,
      widget.userCoords.longitude,
      widget.selectedRadiusKm * 1000,
      vertices: 48,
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

  List<List<double>> _circleRing(
    double lat,
    double lng,
    double radiusMeters, {
    int vertices = 40,
  }) {
    const earthRadius = 6378137.0;
    final latRad = lat * math.pi / 180.0;
    final coords = <List<double>>[];

    for (var i = 0; i <= vertices; i++) {
      final angle = (2 * math.pi * (i % vertices)) / vertices;
      final dLat = (radiusMeters * math.cos(angle)) / earthRadius;
      final dLng =
          (radiusMeters * math.sin(angle)) / (earthRadius * math.cos(latRad));
      coords.add([
        lng + dLng * 180.0 / math.pi,
        lat + dLat * 180.0 / math.pi,
      ]);
    }
    return coords;
  }

  @override
  Widget build(BuildContext context) {
    final target = ml.LatLng(
      widget.userCoords.latitude,
      widget.userCoords.longitude,
    );

    return ml.MapLibreMap(
      styleString: _openFreeMapStyle,
      initialCameraPosition: ml.CameraPosition(
        target: target,
        zoom: widget.isFullScreen ? 15.0 : 14.2,
        tilt: widget.isFullScreen ? 50.0 : 35.0,
      ),
      onMapCreated: _onMapCreated,
      onStyleLoadedCallback: _onStyleLoaded,
      onMapClick: (_, _) {
        if (!widget.isFullScreen) {
          widget.onCardTap?.call();
        }
      },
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
