import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/location_service.dart';
import 'storm_risk_calculator.dart';
import 'storm_risk_config.dart';

class StormWatchState {
  final bool isLoading;
  final bool dataUnavailable;
  final bool isOutdated;
  final StormRiskAssessment? assessment;
  final DateTime? lastUpdatedAt;
  final bool usingMyLocation;
  final String locationLabel;
  final String? errorMessage;

  const StormWatchState({
    this.isLoading = false,
    this.dataUnavailable = false,
    this.isOutdated = false,
    this.assessment,
    this.lastUpdatedAt,
    this.usingMyLocation = false,
    this.locationLabel = StormRiskConfig.colomboLabel,
    this.errorMessage,
  });

  StormWatchState copyWith({
    bool? isLoading,
    bool? dataUnavailable,
    bool? isOutdated,
    StormRiskAssessment? assessment,
    DateTime? lastUpdatedAt,
    bool? usingMyLocation,
    String? locationLabel,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StormWatchState(
      isLoading: isLoading ?? this.isLoading,
      dataUnavailable: dataUnavailable ?? this.dataUnavailable,
      isOutdated: isOutdated ?? this.isOutdated,
      assessment: assessment ?? this.assessment,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      usingMyLocation: usingMyLocation ?? this.usingMyLocation,
      locationLabel: locationLabel ?? this.locationLabel,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class StormWatchService {
  static Future<String> fetchOpenMeteo72hJson({
    required double lat,
    required double lng,
    http.Client? client,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toStringAsFixed(2),
      'longitude': lng.toStringAsFixed(2),
      'hourly': 'wind_gusts_10m,surface_pressure,precipitation',
      'forecast_days': '3',
      'timezone': 'auto',
    });

    final httpClient = client ?? http.Client();
    try {
      final response =
          await httpClient.get(uri).timeout(StormRiskConfig.apiTimeout);
      if (response.statusCode != 200) {
        throw Exception('Open-Meteo HTTP ${response.statusCode}');
      }
      return response.body;
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  static StormRiskAssessment parseOpenMeteo72h(
    String rawJson, {
    DateTime? referenceNow,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final hourly = decoded['hourly'] as Map<String, dynamic>?;
    if (hourly == null) {
      throw const FormatException('Missing hourly object in Open-Meteo payload');
    }

    final rawTimes = (hourly['time'] as List?)?.cast<String>() ?? const [];
    final rawGusts =
        (hourly['wind_gusts_10m'] as List?)?.cast<num?>() ?? const [];
    final rawPressures =
        (hourly['surface_pressure'] as List?)?.cast<num?>() ?? const [];
    final rawPrecip =
        (hourly['precipitation'] as List?)?.cast<num?>() ?? const [];

    final times = <DateTime>[];
    final gusts = <double>[];
    final pressures = <double>[];
    final precips = <double>[];

    for (var i = 0; i < rawTimes.length; i++) {
      final dt = DateTime.tryParse(rawTimes[i]);
      if (dt == null) continue;
      times.add(dt);
      gusts.add((i < rawGusts.length ? rawGusts[i]?.toDouble() : null) ?? 0.0);
      pressures.add(
        (i < rawPressures.length ? rawPressures[i]?.toDouble() : null) ??
            1010.0,
      );
      precips.add(
        (i < rawPrecip.length ? rawPrecip[i]?.toDouble() : null) ?? 0.0,
      );
    }

    if (times.isEmpty) {
      throw const FormatException('Open-Meteo hourly array is empty');
    }

    return StormRiskCalculator.assessFromHourly(
      times: times,
      gustsKmh: gusts,
      pressuresHpa: pressures,
      precipMm: precips,
      referenceNow: referenceNow,
    );
  }
}

class StormWatchNotifier extends Notifier<StormWatchState> {
  Future<String> Function({required double lat, required double lng})?
      debugFetcher;

  @override
  StormWatchState build() {
    Future.microtask(() => loadIfNeeded());
    return const StormWatchState(isLoading: true);
  }

  Future<void> loadIfNeeded({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedJson = prefs.getString(StormRiskConfig.cacheStorageKey);
    final cachedTsMs = prefs.getInt(StormRiskConfig.cacheTimestampKey);
    final cachedLoc = prefs.getString(StormRiskConfig.cacheLocationKey);

    final targetLoc = await _resolveTargetCoordinates();
    final cachedAt = cachedTsMs != null
        ? DateTime.fromMillisecondsSinceEpoch(cachedTsMs)
        : null;

    StormRiskAssessment? cachedAssessment;
    if (cachedJson != null) {
      try {
        cachedAssessment = StormWatchService.parseOpenMeteo72h(cachedJson);
      } catch (e) {
        debugPrint('StormWatch cache parse warning: $e');
      }
    }

    final isCacheFresh = cachedAssessment != null &&
        cachedAt != null &&
        cachedLoc == targetLoc.key &&
        DateTime.now().difference(cachedAt) < StormRiskConfig.refreshInterval;

    if (!forceRefresh && isCacheFresh) {
      state = state.copyWith(
        isLoading: false,
        dataUnavailable: false,
        isOutdated: false,
        assessment: cachedAssessment,
        lastUpdatedAt: cachedAt,
        locationLabel: targetLoc.label,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      isLoading: true,
      locationLabel: targetLoc.label,
      clearError: true,
    );

    try {
      final rawJson = debugFetcher != null
          ? await debugFetcher!(lat: targetLoc.lat, lng: targetLoc.lng)
          : await StormWatchService.fetchOpenMeteo72hJson(
              lat: targetLoc.lat,
              lng: targetLoc.lng,
            );
      final parsed = StormWatchService.parseOpenMeteo72h(rawJson);
      final now = DateTime.now();

      await prefs.setString(StormRiskConfig.cacheStorageKey, rawJson);
      await prefs.setInt(
        StormRiskConfig.cacheTimestampKey,
        now.millisecondsSinceEpoch,
      );
      await prefs.setString(StormRiskConfig.cacheLocationKey, targetLoc.key);

      state = state.copyWith(
        isLoading: false,
        dataUnavailable: false,
        isOutdated: false,
        assessment: parsed,
        lastUpdatedAt: now,
        locationLabel: targetLoc.label,
        clearError: true,
      );
    } catch (e) {
      if (cachedAssessment != null && cachedAt != null) {
        // Older cache exists: show it with explicit "Outdated" warning
        state = state.copyWith(
          isLoading: false,
          dataUnavailable: false,
          isOutdated: true,
          assessment: cachedAssessment,
          lastUpdatedAt: cachedAt,
          locationLabel: targetLoc.label,
          errorMessage: e.toString(),
        );
      } else {
        // No cache at all: show DATA UNAVAILABLE, never show 0 or LOW
        state = state.copyWith(
          isLoading: false,
          dataUnavailable: true,
          isOutdated: false,
          assessment: null,
          locationLabel: targetLoc.label,
          errorMessage: e.toString(),
        );
      }
    }
  }

  Future<void> setUseMyLocation(bool useMyLoc) async {
    state = state.copyWith(usingMyLocation: useMyLoc);
    await loadIfNeeded(forceRefresh: true);
  }

  Future<({double lat, double lng, String label, String key})>
      _resolveTargetCoordinates() async {
    if (!state.usingMyLocation) {
      return (
        lat: StormRiskConfig.colomboLat,
        lng: StormRiskConfig.colomboLng,
        label: StormRiskConfig.colomboLabel,
        key: 'colombo',
      );
    }
    try {
      final coords = await LocationService.getCurrentLocation();
      return (
        lat: coords.latitude,
        lng: coords.longitude,
        label:
            'My Location (${coords.latitude.toStringAsFixed(2)}° N, ${coords.longitude.toStringAsFixed(2)}° E)',
        key:
            '${coords.latitude.toStringAsFixed(2)},${coords.longitude.toStringAsFixed(2)}',
      );
    } catch (_) {
      return (
        lat: StormRiskConfig.colomboLat,
        lng: StormRiskConfig.colomboLng,
        label: '${StormRiskConfig.colomboLabel} (GPS fallback)',
        key: 'colombo',
      );
    }
  }
}

final stormWatchProvider =
    NotifierProvider<StormWatchNotifier, StormWatchState>(() {
  return StormWatchNotifier();
});
