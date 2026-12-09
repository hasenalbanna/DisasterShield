import 'dart:math' as math;
import 'storm_risk_config.dart';

enum StormRiskBand { low, moderate, high, severe }

class StormSignalScore {
  final String id;
  final String title;
  final int points;
  final int maxPoints;
  final String currentValueLabel;
  final String explanation;
  final bool isAvailable;

  const StormSignalScore({
    required this.id,
    required this.title,
    required this.points,
    required this.maxPoints,
    required this.currentValueLabel,
    required this.explanation,
    this.isAvailable = true,
  });

  double get ratio => maxPoints <= 0 ? 0.0 : (points / maxPoints).clamp(0.0, 1.0);
}

class StormHourlyPoint {
  final DateTime time;
  final double windGustKmh;
  final double surfacePressureHpa;
  final double precipitationMm;
  final int indicativeScore;

  const StormHourlyPoint({
    required this.time,
    required this.windGustKmh,
    required this.surfacePressureHpa,
    required this.precipitationMm,
    required this.indicativeScore,
  });
}

class StormRiskAssessment {
  final int scaledScore; // 0..100 scaled from 4 active signals
  final int rawScore; // 0..80 from 4 active signals
  final StormRiskBand band;
  final List<StormSignalScore> signals;
  final List<StormHourlyPoint> hourlyTrend;
  final double peakGust24hKmh;
  final double rain24hMm;
  final double rain72hMm;
  final double currentPressureHpa;
  final double pressureDrop24hHpa;
  final bool isSimulation;

  const StormRiskAssessment({
    required this.scaledScore,
    required this.rawScore,
    required this.band,
    required this.signals,
    required this.hourlyTrend,
    required this.peakGust24hKmh,
    required this.rain24hMm,
    required this.rain72hMm,
    required this.currentPressureHpa,
    required this.pressureDrop24hHpa,
    this.isSimulation = false,
  });
}

class StormRiskCalculator {
  const StormRiskCalculator._();

  static int scoreWindGust(double gustKmh) {
    if (gustKmh >= StormRiskConfig.gustTier3Kmh) {
      return StormRiskConfig.gustTier3Points;
    }
    if (gustKmh >= StormRiskConfig.gustTier2Kmh) {
      return StormRiskConfig.gustTier2Points;
    }
    if (gustKmh >= StormRiskConfig.gustTier1Kmh) {
      return StormRiskConfig.gustTier1Points;
    }
    return 0;
  }

  static int scoreRain24h(double rain24Mm) {
    if (rain24Mm >= StormRiskConfig.rain24Tier3Mm) {
      return StormRiskConfig.rain24Tier3Points;
    }
    if (rain24Mm >= StormRiskConfig.rain24Tier2Mm) {
      return StormRiskConfig.rain24Tier2Points;
    }
    if (rain24Mm >= StormRiskConfig.rain24Tier1Mm) {
      return StormRiskConfig.rain24Tier1Points;
    }
    return 0;
  }

  static int scoreRain72h(double rain72Mm) {
    if (rain72Mm >= StormRiskConfig.rain72Tier3Mm) {
      return StormRiskConfig.rain72Tier3Points;
    }
    if (rain72Mm >= StormRiskConfig.rain72Tier2Mm) {
      return StormRiskConfig.rain72Tier2Points;
    }
    if (rain72Mm >= StormRiskConfig.rain72Tier1Mm) {
      return StormRiskConfig.rain72Tier1Points;
    }
    return 0;
  }

  /// Pressure drop:
  /// - < 4 hPa over 24h = 0 (2 hPa tropical swing does not count)
  /// - 4.0 to 6.9 hPa = 8
  /// - >= 7.0 hPa = 15
  /// - Any surface pressure < 1000 hPa = 15
  static int scorePressure({
    required double pressureDrop24hHpa,
    required double surfacePressureHpa,
  }) {
    var dropScore = 0;
    if (pressureDrop24hHpa >= StormRiskConfig.pressureDropTier2Hpa) {
      dropScore = StormRiskConfig.pressureDropTier2Points;
    } else if (pressureDrop24hHpa >= StormRiskConfig.pressureDropTier1Hpa) {
      dropScore = StormRiskConfig.pressureDropTier1Points;
    }

    final lowPressureScore =
        surfacePressureHpa < StormRiskConfig.lowPressureThresholdHpa
            ? StormRiskConfig.lowPressurePoints
            : 0;

    return math.max(dropScore, lowPressureScore);
  }

  static StormRiskBand bandForScore(int scaledScore) {
    if (scaledScore >= StormRiskConfig.severeMinScore) {
      return StormRiskBand.severe;
    }
    if (scaledScore >= StormRiskConfig.highMinScore) {
      return StormRiskBand.high;
    }
    if (scaledScore >= StormRiskConfig.moderateMinScore) {
      return StormRiskBand.moderate;
    }
    return StormRiskBand.low;
  }

  static int scaleRawScore(int rawTotal) {
    return ((rawTotal / StormRiskConfig.activeMaxRawScore) * 100)
        .round()
        .clamp(0, 100);
  }

  /// Computes the indicative Sri Lanka Risk Score from summary inputs.
  static StormRiskAssessment assessFromValues({
    required double peakGust24hKmh,
    required double rain24hMm,
    required double rain72hMm,
    required double currentPressureHpa,
    required double pressureDrop24hHpa,
    List<StormHourlyPoint> hourlyTrend = const [],
    bool isSimulation = false,
  }) {
    final s1 = scoreWindGust(peakGust24hKmh);
    final s2 = scoreRain24h(rain24hMm);
    final s3 = scoreRain72h(rain72hMm);
    final s4 = scorePressure(
      pressureDrop24hHpa: pressureDrop24hHpa,
      surfacePressureHpa: currentPressureHpa,
    );
    const s5 = 0; // Phase 2: cyclone proximity

    final rawTotal = s1 + s2 + s3 + s4 + s5;
    final scaled = scaleRawScore(rawTotal);
    final band = bandForScore(scaled);

    final pressureText = currentPressureHpa < StormRiskConfig.lowPressureThresholdHpa
        ? '${currentPressureHpa.toStringAsFixed(1)} hPa (<1000 hPa)'
        : '${currentPressureHpa.toStringAsFixed(1)} hPa (-${pressureDrop24hHpa.toStringAsFixed(1)} hPa/24h)';

    final signals = [
      StormSignalScore(
        id: 'wind_gust',
        title: 'Forecast Wind Gust',
        points: s1,
        maxPoints: StormRiskConfig.gustMaxPoints,
        currentValueLabel: 'gust ${peakGust24hKmh.toStringAsFixed(0)} km/h',
        explanation: StormRiskConfig.gustExplanation,
      ),
      StormSignalScore(
        id: 'rain_24h',
        title: '24-Hour Rainfall',
        points: s2,
        maxPoints: StormRiskConfig.rain24MaxPoints,
        currentValueLabel: '${rain24hMm.toStringAsFixed(1)} mm / 24h',
        explanation: StormRiskConfig.rain24Explanation,
      ),
      StormSignalScore(
        id: 'rain_72h',
        title: '72-Hour Rainfall',
        points: s3,
        maxPoints: StormRiskConfig.rain72MaxPoints,
        currentValueLabel: '${rain72hMm.toStringAsFixed(1)} mm / 72h',
        explanation: StormRiskConfig.rain72Explanation,
      ),
      StormSignalScore(
        id: 'pressure',
        title: '24h Pressure Drop',
        points: s4,
        maxPoints: StormRiskConfig.pressureMaxPoints,
        currentValueLabel: pressureText,
        explanation: StormRiskConfig.pressureExplanation,
      ),
      const StormSignalScore(
        id: 'cyclone',
        title: 'Active Cyclone Track',
        points: s5,
        maxPoints: StormRiskConfig.cycloneMaxPoints,
        currentValueLabel: 'Not available yet (Phase 2)',
        explanation: StormRiskConfig.cycloneExplanation,
        isAvailable: false,
      ),
    ];

    return StormRiskAssessment(
      scaledScore: scaled,
      rawScore: rawTotal,
      band: band,
      signals: signals,
      hourlyTrend: hourlyTrend,
      peakGust24hKmh: peakGust24hKmh,
      rain24hMm: rain24hMm,
      rain72hMm: rain72hMm,
      currentPressureHpa: currentPressureHpa,
      pressureDrop24hHpa: pressureDrop24hHpa,
      isSimulation: isSimulation,
    );
  }

  /// Computes both the current assessment and the 72-hour hourly risk trend
  /// from raw Open-Meteo 72-hour arrays.
  static StormRiskAssessment assessFromHourly({
    required List<DateTime> times,
    required List<double> gustsKmh,
    required List<double> pressuresHpa,
    required List<double> precipMm,
    DateTime? referenceNow,
  }) {
    final count = [
      times.length,
      gustsKmh.length,
      pressuresHpa.length,
      precipMm.length,
    ].reduce(math.min);

    if (count == 0) {
      return assessFromValues(
        peakGust24hKmh: 0,
        rain24hMm: 0,
        rain72hMm: 0,
        currentPressureHpa: 1010,
        pressureDrop24hHpa: 0,
      );
    }

    final now = referenceNow ?? DateTime.now();
    var nowIdx = 0;
    for (var i = 0; i < count; i++) {
      if (!times[i].isBefore(DateTime(now.year, now.month, now.day, now.hour))) {
        nowIdx = i;
        break;
      }
    }

    // Total 72h rainfall across the forecast window
    final rain72h = precipMm.take(count).fold<double>(0.0, (a, b) => a + b);

    // Build per-hour trend using a rolling 24h forward rain & gust window and 24h pressure drop
    final trend = <StormHourlyPoint>[];
    for (var i = 0; i < count; i++) {
      final windowEnd = math.min(count, i + 24);
      var rollingRain24 = 0.0;
      var rollingGust24 = gustsKmh[i];
      for (var j = i; j < windowEnd; j++) {
        rollingRain24 += precipMm[j];
        if (gustsKmh[j] > rollingGust24) rollingGust24 = gustsKmh[j];
      }

      final pressureDrop = _maxPressureDropWithin24h(pressuresHpa, i, windowEnd);
      final raw = scoreWindGust(rollingGust24) +
          scoreRain24h(rollingRain24) +
          scoreRain72h(rain72h) +
          scorePressure(
            pressureDrop24hHpa: pressureDrop,
            surfacePressureHpa: pressuresHpa[i],
          );

      trend.add(
        StormHourlyPoint(
          time: times[i],
          windGustKmh: gustsKmh[i],
          surfacePressureHpa: pressuresHpa[i],
          precipitationMm: precipMm[i],
          indicativeScore: scaleRawScore(raw),
        ),
      );
    }

    // Current snapshot from nowIdx over next 24h
    final end24 = math.min(count, nowIdx + 24);
    var rain24hNow = 0.0;
    var peakGust24hNow = gustsKmh[nowIdx];
    for (var j = nowIdx; j < end24; j++) {
      rain24hNow += precipMm[j];
      if (gustsKmh[j] > peakGust24hNow) peakGust24hNow = gustsKmh[j];
    }
    final pressureDropNow =
        _maxPressureDropWithin24h(pressuresHpa, nowIdx, end24);

    return assessFromValues(
      peakGust24hKmh: peakGust24hNow,
      rain24hMm: rain24hNow,
      rain72hMm: rain72h,
      currentPressureHpa: pressuresHpa[nowIdx],
      pressureDrop24hHpa: pressureDropNow,
      hourlyTrend: trend,
    );
  }

  static double _maxPressureDropWithin24h(
    List<double> pressures,
    int startIdx,
    int endIdx,
  ) {
    final startP = pressures[startIdx];
    var minFutureP = startP;
    for (var j = startIdx; j < endIdx; j++) {
      if (pressures[j] < minFutureP) {
        minFutureP = pressures[j];
      }
    }
    return math.max(0.0, startP - minFutureP);
  }
}
