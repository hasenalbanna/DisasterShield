/// Single source of truth for all Storm Watch risk thresholds, weights,
/// bands, coordinates, and safety copy. Tune values here without touching UI/API code.
class StormRiskConfig {
  StormRiskConfig._();

  // Default location: Colombo, Sri Lanka
  static const double colomboLat = 6.93;
  static const double colomboLng = 79.85;
  static const String colomboLabel = 'Colombo (6.93° N, 79.85° E)';

  // Cache & refresh policy
  static const Duration refreshInterval = Duration(minutes: 30);
  static const Duration apiTimeout = Duration(seconds: 8);
  static const String cacheStorageKey = 'storm_watch_open_meteo_cache_v1';
  static const String cacheTimestampKey = 'storm_watch_open_meteo_ts_v1';
  static const String cacheLocationKey = 'storm_watch_open_meteo_loc_v1';

  // Active signal scaling: 4 of 5 signals implemented in Phase 1 (max raw = 80)
  static const int activeSignalCount = 4;
  static const int totalSignalCount = 5;
  static const int activeMaxRawScore =
      gustMaxPoints + rain24MaxPoints + rain72MaxPoints + pressureMaxPoints; // 80

  // 1. Forecast Wind Gust (km/h) -> 0..25 pts
  static const int gustMaxPoints = 25;
  static const double gustTier1Kmh = 30.0;
  static const int gustTier1Points = 8;
  static const double gustTier2Kmh = 50.0;
  static const int gustTier2Points = 16;
  static const double gustTier3Kmh = 70.0;
  static const int gustTier3Points = 25;

  // 2. 24-Hour Rainfall (mm) -> 0..25 pts
  static const int rain24MaxPoints = 25;
  static const double rain24Tier1Mm = 10.0;
  static const int rain24Tier1Points = 8;
  static const double rain24Tier2Mm = 40.0;
  static const int rain24Tier2Points = 17;
  static const double rain24Tier3Mm = 100.0;
  static const int rain24Tier3Points = 25;

  // 3. 72-Hour Rainfall (mm) -> 0..15 pts
  static const int rain72MaxPoints = 15;
  static const double rain72Tier1Mm = 30.0;
  static const int rain72Tier1Points = 5;
  static const double rain72Tier2Mm = 80.0;
  static const int rain72Tier2Points = 10;
  static const double rain72Tier3Mm = 150.0;
  static const int rain72Tier3Points = 15;

  // 4. 24h Pressure Drop & Low Pressure (hPa) -> 0..15 pts
  // Note: <4 hPa swing is normal in the tropics and scores 0.
  static const int pressureMaxPoints = 15;
  static const double pressureDropTier1Hpa = 4.0;
  static const int pressureDropTier1Points = 8;
  static const double pressureDropTier2Hpa = 7.0;
  static const int pressureDropTier2Points = 15;
  static const double lowPressureThresholdHpa = 1000.0;
  static const int lowPressurePoints = 15;

  // 5. Active Cyclone Proximity & Heading (Phase 2) -> 0..20 pts
  static const int cycloneMaxPoints = 20;

  // Risk Band Thresholds (0..100 scaled)
  static const int moderateMinScore = 25;
  static const int highMinScore = 50;
  static const int severeMinScore = 75;

  // One-sentence explanations per signal
  static const String gustExplanation =
      'Peak forecast wind gusts indicate how strongly trees, roofs, and power lines may be impacted.';
  static const String rain24Explanation =
      'Heavy rain forecast over the next 24 hours increases flash-flood and road-waterlogging risk.';
  static const String rain72Explanation =
      'Multi-day rainfall saturates soil and raises river levels and landslide risk.';
  static const String pressureExplanation =
      'A pressure drop of 4 hPa or more over 24 hours, or pressure below 1000 hPa, indicates a strengthening weather system.';
  static const String cycloneExplanation =
      'Measures how close an active Bay of Bengal or Indian Ocean cyclone is and whether its track points toward Sri Lanka.';

  // Safety & attribution copy
  static const String officialWarningNote =
      'Follow official Department of Meteorology warnings.';
  static const String indicativeScoreLabel = 'Indicative risk score';
  static const String simulationBannerText = 'SIMULATION - NOT REAL DATA';

  static String footerText(String updatedLabel) =>
      'Data: Open-Meteo (CC BY 4.0) · Updated: $updatedLabel. Forecast indicates risk only. $officialWarningNote';
}
