import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/hazard_model.dart';

/// Service computing distance between user location and danger zones, providing proximity audio-haptic warnings
class ProximitySonarService extends ChangeNotifier {
  static final ProximitySonarService _instance = ProximitySonarService._internal();
  factory ProximitySonarService() => _instance;
  ProximitySonarService._internal();

  bool _isSonarActive = true;
  bool get isSonarActive => _isSonarActive;

  HazardModel? _nearestHazard;
  HazardModel? get nearestHazard => _nearestHazard;

  double _nearestDistanceMeters = 99999.0;
  double get nearestDistanceMeters => _nearestDistanceMeters;

  bool get isInsideDangerZone => _nearestDistanceMeters <= 350.0;

  void toggleSonar() {
    _isSonarActive = !_isSonarActive;
    notifyListeners();
  }

  void evaluateProximity({
    required double userLat,
    required double userLng,
    required List<HazardModel> hazards,
  }) {
    if (!_isSonarActive || hazards.isEmpty) {
      _nearestHazard = null;
      _nearestDistanceMeters = 99999.0;
      notifyListeners();
      return;
    }

    HazardModel? closest;
    double minDistance = double.infinity;

    for (final hazard in hazards) {
      final d = _haversineDistance(userLat, userLng, hazard.latitude, hazard.longitude);
      if (d < minDistance) {
        minDistance = d;
        closest = hazard;
      }
    }

    _nearestHazard = closest;
    _nearestDistanceMeters = minDistance;
    notifyListeners();
  }

  double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0; // Earth radius in meters
    final phi1 = lat1 * pi / 180.0;
    final phi2 = lat2 * pi / 180.0;
    final deltaPhi = (lat2 - lat1) * pi / 180.0;
    final deltaLambda = (lon2 - lon1) * pi / 180.0;

    final a = sin(deltaPhi / 2.0) * sin(deltaPhi / 2.0) +
        cos(phi1) * cos(phi2) * sin(deltaLambda / 2.0) * sin(deltaLambda / 2.0);
    final c = 2.0 * atan2(sqrt(a), sqrt(1.0 - a));

    return r * c;
  }
}
