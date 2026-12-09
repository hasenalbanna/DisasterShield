import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/features/storm_watch/data/storm_risk_calculator.dart';
import 'package:mobile/features/storm_watch/data/storm_risk_config.dart';
import 'package:mobile/features/storm_watch/data/storm_watch_service.dart';

void main() {
  group('StormRiskCalculator thresholds & edges', () {
    test('Wind gust threshold edges', () {
      expect(StormRiskCalculator.scoreWindGust(29.9), 0);
      expect(StormRiskCalculator.scoreWindGust(30.0), 8);
      expect(StormRiskCalculator.scoreWindGust(49.9), 8);
      expect(StormRiskCalculator.scoreWindGust(50.0), 16);
      expect(StormRiskCalculator.scoreWindGust(69.9), 16);
      expect(StormRiskCalculator.scoreWindGust(70.0), 25);
    });

    test('24-hour rainfall threshold edges', () {
      expect(StormRiskCalculator.scoreRain24h(9.9), 0);
      expect(StormRiskCalculator.scoreRain24h(10.0), 8);
      expect(StormRiskCalculator.scoreRain24h(39.9), 8);
      expect(StormRiskCalculator.scoreRain24h(40.0), 17);
      expect(StormRiskCalculator.scoreRain24h(99.9), 17);
      expect(StormRiskCalculator.scoreRain24h(100.0), 25);
    });

    test('72-hour rainfall threshold edges', () {
      expect(StormRiskCalculator.scoreRain72h(29.9), 0);
      expect(StormRiskCalculator.scoreRain72h(30.0), 5);
      expect(StormRiskCalculator.scoreRain72h(79.9), 5);
      expect(StormRiskCalculator.scoreRain72h(80.0), 10);
      expect(StormRiskCalculator.scoreRain72h(149.9), 10);
      expect(StormRiskCalculator.scoreRain72h(150.0), 15);
    });

    test('Pressure drop rule ignores 2 hPa tropical swing and triggers <1000 hPa', () {
      // Normal 2 hPa tropical swing -> 0
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 2.0,
          surfacePressureHpa: 1009.0,
        ),
        0,
      );
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 3.9,
          surfacePressureHpa: 1005.0,
        ),
        0,
      );
      // 4.0 to 6.9 hPa -> 8
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 4.0,
          surfacePressureHpa: 1005.0,
        ),
        8,
      );
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 6.9,
          surfacePressureHpa: 1002.0,
        ),
        8,
      );
      // >= 7.0 hPa -> 15
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 7.0,
          surfacePressureHpa: 1001.0,
        ),
        15,
      );
      // Any pressure < 1000 hPa -> 15 even with 0 drop
      expect(
        StormRiskCalculator.scorePressure(
          pressureDrop24hHpa: 0.0,
          surfacePressureHpa: 999.9,
        ),
        15,
      );
    });

    test('Scales total / 80 * 100 and marks Signal 5 as Phase 2', () {
      // Max active: 25 + 25 + 15 + 15 = 80 -> scaled 100 (SEVERE)
      final maxAssess = StormRiskCalculator.assessFromValues(
        peakGust24hKmh: 75,
        rain24hMm: 110,
        rain72hMm: 160,
        currentPressureHpa: 995,
        pressureDrop24hHpa: 8,
      );
      expect(maxAssess.rawScore, 80);
      expect(maxAssess.scaledScore, 100);
      expect(maxAssess.band, StormRiskBand.severe);

      final cycloneSignal =
          maxAssess.signals.firstWhere((s) => s.id == 'cyclone');
      expect(cycloneSignal.points, 0);
      expect(cycloneSignal.isAvailable, false);
      expect(cycloneSignal.currentValueLabel, 'Not available yet (Phase 2)');

      // Half active: 16 + 17 + 5 + 8 = 46 -> 46/80*100 = 57 (HIGH)
      final midAssess = StormRiskCalculator.assessFromValues(
        peakGust24hKmh: 55,
        rain24hMm: 50,
        rain72hMm: 40,
        currentPressureHpa: 1004,
        pressureDrop24hHpa: 5,
      );
      expect(midAssess.rawScore, 46);
      expect(midAssess.scaledScore, 57);
      expect(midAssess.band, StormRiskBand.high);
    });
  });

  group('StormWatchNotifier API-failure & cache handling', () {
    test('API fails with no cache -> dataUnavailable=true, never LOW/0', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(stormWatchProvider.notifier);
      notifier.debugFetcher = ({required lat, required lng}) async {
        throw Exception('Simulated network failure');
      };

      await notifier.loadIfNeeded(forceRefresh: true);
      final state = container.read(stormWatchProvider);

      expect(state.dataUnavailable, true);
      expect(state.assessment, isNull);
      expect(state.isOutdated, false);
    });

    test('API fails with older cache -> shows cached assessment with isOutdated=true', () async {
      final oldTs = DateTime.now()
          .subtract(const Duration(hours: 2))
          .millisecondsSinceEpoch;
      const samplePayload = '''
{
  "hourly": {
    "time": ["2026-12-10T00:00", "2026-12-10T01:00"],
    "wind_gusts_10m": [35.0, 42.0],
    "surface_pressure": [1008.0, 1007.5],
    "precipitation": [2.0, 4.0]
  }
}
''';

      SharedPreferences.setMockInitialValues({
        StormRiskConfig.cacheStorageKey: samplePayload,
        StormRiskConfig.cacheTimestampKey: oldTs,
        StormRiskConfig.cacheLocationKey: 'colombo',
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(stormWatchProvider.notifier);
      notifier.debugFetcher = ({required lat, required lng}) async {
        throw Exception('Simulated offline');
      };

      await notifier.loadIfNeeded(forceRefresh: true);
      final state = container.read(stormWatchProvider);

      expect(state.dataUnavailable, false);
      expect(state.isOutdated, true);
      expect(state.assessment, isNotNull);
      expect(state.assessment!.scaledScore, greaterThan(0));
    });
  });
}
