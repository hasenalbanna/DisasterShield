import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/hazard_model.dart';
import 'location_service.dart';

class SriLankaFloodBasin {
  final String name;
  final String districts;
  final String monsoonPeak;
  final String historicalSeverity;
  final GeoCoordinates center;

  const SriLankaFloodBasin({
    required this.name,
    required this.districts,
    required this.monsoonPeak,
    required this.historicalSeverity,
    required this.center,
  });
}

class HourlyWeatherSlot {
  final String hourLabel;
  final int rainProbabilityPct;
  final double precipitationMm;
  final int weatherCode;

  const HourlyWeatherSlot({
    required this.hourLabel,
    required this.rainProbabilityPct,
    required this.precipitationMm,
    required this.weatherCode,
  });
}

class LiveWeatherSnapshot {
  final double temperatureC;
  final double rainMmPerHour;
  final double windSpeedKmh;
  final double pressureHpa;
  final int humidityPct;
  final int weatherCode;
  final String conditionLabel;
  final double forecast24hRainMm;
  final String floodThreatLevel; // LOW, MODERATE, HIGH, CRITICAL
  final String watchLevel; // WATCH LVL 1..4
  final SriLankaFloodBasin nearestBasin;
  final double nearestBasinDistanceKm;
  final List<HourlyWeatherSlot> hourlyForecast;
  final bool isLive;
  final DateTime fetchedAt;

  const LiveWeatherSnapshot({
    required this.temperatureC,
    required this.rainMmPerHour,
    required this.windSpeedKmh,
    required this.pressureHpa,
    required this.humidityPct,
    required this.weatherCode,
    required this.conditionLabel,
    required this.forecast24hRainMm,
    required this.floodThreatLevel,
    required this.watchLevel,
    required this.nearestBasin,
    required this.nearestBasinDistanceKm,
    required this.hourlyForecast,
    required this.isLive,
    required this.fetchedAt,
  });
}

/// Fetches real-time weather & 24h rainfall predictions from Open-Meteo (ERA5/ECMWF)
/// and correlates them with Sri Lanka's DMC/DesInventar high-risk river basins.
class OpenMeteoWeatherService {
  static const List<SriLankaFloodBasin> sriLankaFloodBasins = [
    SriLankaFloodBasin(
      name: 'Kelani Ganga Basin',
      districts: 'Colombo, Gampaha, Kaduwela',
      monsoonPeak: 'South-West Monsoon (May–Sep)',
      historicalSeverity: 'CRITICAL (Dense urban floodplain)',
      center: GeoCoordinates(latitude: 6.9497, longitude: 79.9200),
    ),
    SriLankaFloodBasin(
      name: 'Kalu Ganga Basin',
      districts: 'Ratnapura, Kalutara, Horana',
      monsoonPeak: 'South-West Monsoon (May–Sep)',
      historicalSeverity: 'CRITICAL (Flash flood & landslide zone)',
      center: GeoCoordinates(latitude: 6.6828, longitude: 80.3992),
    ),
    SriLankaFloodBasin(
      name: 'Gin Ganga Basin',
      districts: 'Galle, Baddegama, Thawalama',
      monsoonPeak: 'South-West & Inter-Monsoon',
      historicalSeverity: 'HIGH (Lowland & coastal inundation)',
      center: GeoCoordinates(latitude: 6.1400, longitude: 80.2200),
    ),
    SriLankaFloodBasin(
      name: 'Nilwala Ganga Basin',
      districts: 'Matara, Akuressa, Thihagoda',
      monsoonPeak: 'South-West & North-East Monsoon',
      historicalSeverity: 'HIGH (Agricultural & town basin)',
      center: GeoCoordinates(latitude: 5.9750, longitude: 80.5200),
    ),
    SriLankaFloodBasin(
      name: 'Mahaweli Ganga Basin',
      districts: 'Kandy, Polonnaruwa, Trincomalee',
      monsoonPeak: 'North-East Monsoon (Nov–Feb)',
      historicalSeverity: 'HIGH (Spillway & downstream delta)',
      center: GeoCoordinates(latitude: 7.2700, longitude: 80.6000),
    ),
  ];

  static ({SriLankaFloodBasin basin, double distanceKm}) findNearestBasin(
    double lat,
    double lng,
  ) {
    final pos = GeoCoordinates(latitude: lat, longitude: lng);
    var best = sriLankaFloodBasins.first;
    var bestMeters = double.infinity;

    for (final basin in sriLankaFloodBasins) {
      final d = LocationService.distanceBetween(pos, basin.center);
      if (d < bestMeters) {
        bestMeters = d;
        best = basin;
      }
    }
    return (basin: best, distanceKm: bestMeters / 1000.0);
  }

  static Future<LiveWeatherSnapshot> fetchLiveWeather(
    double lat,
    double lng,
  ) async {
    final nearest = findNearestBasin(lat, lng);

    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lng.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,rain,precipitation,weather_code,surface_pressure,wind_speed_10m',
        'hourly': 'precipitation_probability,precipitation,weather_code',
        'forecast_days': '2',
        'timezone': 'auto',
      });

      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) {
        return fallbackSnapshot(lat, lng);
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>? ?? {};
      final hourly = json['hourly'] as Map<String, dynamic>? ?? {};

      final temp = (current['temperature_2m'] as num?)?.toDouble() ?? 28.0;
      final humidity =
          (current['relative_humidity_2m'] as num?)?.toInt() ?? 82;
      final rain = (current['rain'] as num?)?.toDouble() ??
          (current['precipitation'] as num?)?.toDouble() ??
          0.0;
      final wind = (current['wind_speed_10m'] as num?)?.toDouble() ?? 14.0;
      final pressure =
          (current['surface_pressure'] as num?)?.toDouble() ?? 1008.0;
      final code = (current['weather_code'] as num?)?.toInt() ?? 3;

      final times = (hourly['time'] as List?)?.cast<String>() ?? const [];
      final probs =
          (hourly['precipitation_probability'] as List?)?.cast<num?>() ??
              const [];
      final precips =
          (hourly['precipitation'] as List?)?.cast<num?>() ?? const [];
      final codes =
          (hourly['weather_code'] as List?)?.cast<num?>() ?? const [];

      final now = DateTime.now();
      var startIdx = 0;
      for (var i = 0; i < times.length; i++) {
        final dt = DateTime.tryParse(times[i]);
        if (dt != null && !dt.isBefore(DateTime(now.year, now.month, now.day, now.hour))) {
          startIdx = i;
          break;
        }
      }

      var rain24h = 0.0;
      final end24 = (startIdx + 24) < precips.length ? startIdx + 24 : precips.length;
      for (var i = startIdx; i < end24; i++) {
        rain24h += (precips[i]?.toDouble() ?? 0.0);
      }

      final slots = <HourlyWeatherSlot>[];
      for (var offset = 0; offset < 5; offset++) {
        final idx = startIdx + offset;
        if (idx >= times.length) break;
        final dt = DateTime.tryParse(times[idx]);
        final label = dt != null
            ? '${dt.hour.toString().padLeft(2, '0')}:00'
            : '+${offset}h';
        slots.add(
          HourlyWeatherSlot(
            hourLabel: label,
            rainProbabilityPct: (idx < probs.length ? probs[idx]?.toInt() : null) ?? 0,
            precipitationMm:
                (idx < precips.length ? precips[idx]?.toDouble() : null) ?? 0.0,
            weatherCode:
                (idx < codes.length ? codes[idx]?.toInt() : null) ?? code,
          ),
        );
      }

      final assessment = _assessFloodThreat(
        rainMmPerHour: rain,
        forecast24hRainMm: rain24h,
        pressureHpa: pressure,
        humidityPct: humidity,
      );

      return LiveWeatherSnapshot(
        temperatureC: temp,
        rainMmPerHour: rain,
        windSpeedKmh: wind,
        pressureHpa: pressure,
        humidityPct: humidity,
        weatherCode: code,
        conditionLabel: weatherLabelForCode(code),
        forecast24hRainMm: rain24h,
        floodThreatLevel: assessment.threatLevel,
        watchLevel: assessment.watchLevel,
        nearestBasin: nearest.basin,
        nearestBasinDistanceKm: nearest.distanceKm,
        hourlyForecast: slots.isNotEmpty ? slots : _fallbackSlots(),
        isLive: true,
        fetchedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Open-Meteo fetch fallback: $e');
      return fallbackSnapshot(lat, lng);
    }
  }

  static LiveWeatherSnapshot fallbackSnapshot(double lat, double lng) {
    final nearest = findNearestBasin(lat, lng);
    return LiveWeatherSnapshot(
      temperatureC: 28.0,
      rainMmPerHour: 14.5,
      windSpeedKmh: 24.0,
      pressureHpa: 1004.0,
      humidityPct: 88,
      weatherCode: 80,
      conditionLabel: 'Monsoon Showers',
      forecast24hRainMm: 42.0,
      floodThreatLevel: 'HIGH',
      watchLevel: 'WATCH LVL 3',
      nearestBasin: nearest.basin,
      nearestBasinDistanceKm: nearest.distanceKm,
      hourlyForecast: _fallbackSlots(),
      isLive: false,
      fetchedAt: DateTime.now(),
    );
  }

  static List<HourlyWeatherSlot> _fallbackSlots() {
    final baseHour = DateTime.now().hour;
    return [
      HourlyWeatherSlot(
        hourLabel: '${baseHour.toString().padLeft(2, '0')}:00',
        rainProbabilityPct: 85,
        precipitationMm: 6.4,
        weatherCode: 80,
      ),
      HourlyWeatherSlot(
        hourLabel: '${((baseHour + 1) % 24).toString().padLeft(2, '0')}:00',
        rainProbabilityPct: 90,
        precipitationMm: 8.2,
        weatherCode: 95,
      ),
      HourlyWeatherSlot(
        hourLabel: '${((baseHour + 2) % 24).toString().padLeft(2, '0')}:00',
        rainProbabilityPct: 80,
        precipitationMm: 5.0,
        weatherCode: 80,
      ),
      HourlyWeatherSlot(
        hourLabel: '${((baseHour + 3) % 24).toString().padLeft(2, '0')}:00',
        rainProbabilityPct: 65,
        precipitationMm: 2.1,
        weatherCode: 61,
      ),
      HourlyWeatherSlot(
        hourLabel: '${((baseHour + 4) % 24).toString().padLeft(2, '0')}:00',
        rainProbabilityPct: 45,
        precipitationMm: 0.6,
        weatherCode: 3,
      ),
    ];
  }

  static ({String threatLevel, String watchLevel}) _assessFloodThreat({
    required double rainMmPerHour,
    required double forecast24hRainMm,
    required double pressureHpa,
    required int humidityPct,
  }) {
    if (rainMmPerHour >= 30.0 || forecast24hRainMm >= 100.0) {
      return (threatLevel: 'CRITICAL', watchLevel: 'WATCH LVL 4');
    }
    if (rainMmPerHour >= 10.0 ||
        forecast24hRainMm >= 40.0 ||
        (pressureHpa < 1002 && humidityPct >= 88)) {
      return (threatLevel: 'HIGH', watchLevel: 'WATCH LVL 3');
    }
    if (rainMmPerHour >= 2.0 || forecast24hRainMm >= 12.0) {
      return (threatLevel: 'MODERATE', watchLevel: 'WATCH LVL 2');
    }
    return (threatLevel: 'LOW', watchLevel: 'WATCH LVL 1');
  }

  static String weatherLabelForCode(int code) {
    if (code == 0) return 'Clear Sky';
    if (code <= 3) return 'Partly Cloudy';
    if (code <= 48) return 'Humid Mist / Fog';
    if (code <= 57) return 'Light Drizzle';
    if (code <= 65) return 'Monsoon Rain';
    if (code <= 82) return 'Heavy Rain Showers';
    if (code >= 95) return 'Thunderstorm Alert';
    return 'Cloudy Conditions';
  }

  static IconData iconForWeatherCode(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 3) return Icons.cloud_rounded;
    if (code <= 48) return Icons.foggy;
    if (code <= 65) return Icons.water_drop_rounded;
    if (code <= 82) return Icons.grain_rounded;
    return Icons.thunderstorm_rounded;
  }
}
