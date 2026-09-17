import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/hazard_model.dart';
import 'auth_service.dart';

class BlackboxRecord {
  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracy;
  final int batteryPercentage;
  final DateTime recordedAt;
  final bool isSynced;

  const BlackboxRecord({
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.accuracy,
    required this.batteryPercentage,
    required this.recordedAt,
    this.isSynced = false,
  });

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'accuracy': accuracy,
    'batteryPercentage': batteryPercentage,
    'recordedAt': recordedAt.toIso8601String(),
    'isSynced': isSynced,
  };

  factory BlackboxRecord.fromJson(Map<String, dynamic> json) => BlackboxRecord(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    altitude: (json['altitude'] as num?)?.toDouble(),
    accuracy: (json['accuracy'] as num?)?.toDouble(),
    batteryPercentage: (json['batteryPercentage'] as num?)?.toInt() ?? 85,
    recordedAt: json['recordedAt'] != null
        ? DateTime.tryParse(json['recordedAt'] as String) ?? DateTime.now()
        : DateTime.now(),
    isSynced: json['isSynced'] as bool? ?? false,
  );
}

class BlackboxLocationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static BlackboxRecord? _latestRecord;
  static final List<BlackboxRecord> _history = [];

  static BlackboxRecord get latestRecord {
    if (_latestRecord != null) return _latestRecord!;
    // Default initial location if not recorded yet (e.g. Colombo District)
    return BlackboxRecord(
      latitude: 6.9271,
      longitude: 79.8612,
      altitude: 12.0,
      accuracy: 4.5,
      batteryPercentage: 88,
      recordedAt: DateTime.now(),
      isSynced: true,
    );
  }

  static List<BlackboxRecord> get history => List.unmodifiable(_history);

  /// Saves telemetry locally and pushes to Firestore `/cases/blackbox_{userId}` and `/blackbox_telemetry`
  static Future<void> recordTelemetry(
    GeoCoordinates coords, {
    int batteryPercentage = 85,
  }) async {
    final record = BlackboxRecord(
      latitude: coords.latitude,
      longitude: coords.longitude,
      altitude: coords.altitude ?? 15.0,
      accuracy: coords.accuracy ?? 5.0,
      batteryPercentage: batteryPercentage,
      recordedAt: DateTime.now(),
      isSynced: false,
    );

    _latestRecord = record;
    _history.insert(0, record);
    if (_history.length > 50) {
      _history.removeLast();
    }

    // Push to Firestore asynchronously
    try {
      final user = AuthService.currentProfile;
      final userId = user?.uid ?? 'usr_hasen_rescue';
      final userName = user?.displayName ?? 'MRA Hasen';

      final payload = {
        'userId': userId,
        'userName': userName,
        'coordinates': coords.toJson(),
        'batteryPercentage': batteryPercentage,
        'recordedAt': DateTime.now().toIso8601String(),
        'serverTimestamp': FieldValue.serverTimestamp(),
      };

      // Push to dedicated blackbox telemetry doc and case tracker
      await _firestore.collection('blackbox_telemetry').doc(userId).set(payload, SetOptions(merge: true));
      _latestRecord = BlackboxRecord(
        latitude: record.latitude,
        longitude: record.longitude,
        altitude: record.altitude,
        accuracy: record.accuracy,
        batteryPercentage: record.batteryPercentage,
        recordedAt: record.recordedAt,
        isSynced: true,
      );
      debugPrint('Blackbox telemetry synced for user $userId');
    } catch (e) {
      debugPrint('Blackbox telemetry offline or timeout: $e');
    }
  }
}
