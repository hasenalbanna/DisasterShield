import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../models/hazard_model.dart';
import '../services/location_service.dart';
import '../services/firebase_hazard_service.dart';
import '../services/local_storage_service.dart';
import '../services/open_meteo_weather_service.dart';

/// Riverpod 3 Notifier for ThemeMode
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void toggle() {
    state = (state == ThemeMode.light) ? ThemeMode.dark : ThemeMode.light;
  }

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});

/// Navigation Shell Tab Index Notifier
class BottomNavNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) {
    state = index;
  }
}

final bottomNavIndexProvider = NotifierProvider<BottomNavNotifier, int>(() {
  return BottomNavNotifier();
});

/// FutureProvider for user's current GPS coordinates
final currentLocationProvider = FutureProvider<GeoCoordinates>((ref) async {
  return await LocationService.getCurrentLocation();
});

/// Focus coordinate for map auto-panning
class MapFocusNotifier extends Notifier<GeoCoordinates?> {
  @override
  GeoCoordinates? build() => null;

  void setCoordinate(GeoCoordinates? coords) {
    state = coords;
  }
}

final mapFocusCoordinateProvider = NotifierProvider<MapFocusNotifier, GeoCoordinates?>(() {
  return MapFocusNotifier();
});

/// Default initial disaster hazard catalog
final List<HazardModel> defaultIncidentCatalog = [
  HazardModel(
    id: 'hz_9982341af',
    hazardId: 'hz_9982341af',
    reportedBy: 'usr_7726158bc',
    reporterName: 'MRA Hasen (Lead Warden)',
    category: 'SEVERE_FLOOD',
    coordinates: const GeoCoordinates(latitude: 6.9271, longitude: 79.8612),
    geohash: 'tc3p18u',
    ward: 'Ward 12 - Riverbank Zone',
    description: 'Rapidly rising water level exceeding 1.25m. Bridge access submerged.',
    mediaUrl: 'assets/images/flood.png',
    status: 'AREA_ALERT',
    dangerRadiusMeters: 320.0,
    verificationCount: 12,
    peopleAtRiskCount: 38,
    aiAnalysis: const AiAnalysisResult(
      imageConfidence: 0.95,
      hazardDetected: 'SEVERE_FLOOD',
      isAuthentic: true,
      locationMatch: true,
      weatherSupport: true,
      clusterCount: 6,
      urgencyScore: 9.1,
      assignedStatus: 'AREA_ALERT',
      reasoning: 'Monsoon precipitation models correlate with 6 independent cluster reports.',
    ),
    createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
  ),
  HazardModel(
    id: 'hz_8812903bc',
    hazardId: 'hz_8812903bc',
    reportedBy: 'usr_3381921de',
    reporterName: 'Field Inspector David',
    category: 'POWER_HAZARD',
    coordinates: const GeoCoordinates(latitude: 6.9312, longitude: 79.8584),
    geohash: 'tc3p19a',
    ward: 'Crossway Blvd & 5th Ave',
    description: 'High-voltage electric transmission line snapped and sparking on wet road.',
    mediaUrl: 'assets/images/power_hazard.png',
    status: 'COUNCIL_TICKET',
    dangerRadiusMeters: 180.0,
    verificationCount: 7,
    peopleAtRiskCount: 14,
    aiAnalysis: const AiAnalysisResult(
      imageConfidence: 0.89,
      hazardDetected: 'LIVE_POWER_LINE',
      isAuthentic: true,
      locationMatch: true,
      weatherSupport: false,
      clusterCount: 4,
      urgencyScore: 8.2,
      assignedStatus: 'COUNCIL_TICKET',
      reasoning: 'Exposed live power wire on pedestrian sidewalk.',
    ),
    createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
  ),
  HazardModel(
    id: 'hz_7719284cd',
    hazardId: 'hz_7719284cd',
    reportedBy: 'usr_9918237fa',
    reporterName: 'Citizen Sarah Connor',
    category: 'BLOCKED_ROAD',
    coordinates: const GeoCoordinates(latitude: 6.9205, longitude: 79.8690),
    geohash: 'tc3p20b',
    ward: 'North Arterial Bypass - KM 14',
    description: 'Fallen trees and rock debris completely blocking twin northbound lanes.',
    mediaUrl: 'assets/images/fallen_tree.png',
    status: 'PUBLISHED',
    dangerRadiusMeters: 220.0,
    verificationCount: 9,
    peopleAtRiskCount: 22,
    aiAnalysis: const AiAnalysisResult(
      imageConfidence: 0.83,
      hazardDetected: 'DEBRIS_OBSTRUCTION',
      isAuthentic: true,
      locationMatch: true,
      weatherSupport: true,
      clusterCount: 3,
      urgencyScore: 6.8,
      assignedStatus: 'PUBLISHED',
      reasoning: 'Roadway blocked by mudflow, traffic rerouted.',
    ),
    createdAt: DateTime.now().subtract(const Duration(minutes: 35)),
  ),
  HazardModel(
    id: 'hz_6621980de',
    hazardId: 'hz_6621980de',
    reportedBy: 'usr_5518291gh',
    reporterName: 'Rescuer Marcus Wright',
    category: 'LANDSLIDE',
    coordinates: const GeoCoordinates(latitude: 6.9338, longitude: 79.8652),
    geohash: 'tc3p22c',
    ward: 'Ridge Crest Sector B',
    description: 'Hillside earth slip threatening 4 homes. Ground shifting detected.',
    mediaUrl: 'assets/images/landslide.png',
    status: 'AREA_ALERT',
    dangerRadiusMeters: 280.0,
    verificationCount: 15,
    peopleAtRiskCount: 26,
    aiAnalysis: const AiAnalysisResult(
      imageConfidence: 0.92,
      hazardDetected: 'SLOPE_LIQUEFACTION',
      isAuthentic: true,
      locationMatch: true,
      weatherSupport: true,
      clusterCount: 5,
      urgencyScore: 8.8,
      assignedStatus: 'AREA_ALERT',
      reasoning: 'Soil moisture saturation exceeds 94%, slope failure verified.',
    ),
    createdAt: DateTime.now().subtract(const Duration(minutes: 50)),
  ),
  HazardModel(
    id: 'hz_5518293ef',
    hazardId: 'hz_5518293ef',
    reportedBy: 'usr_8829104ij',
    reporterName: 'Officer Elena Rodriguez',
    category: 'SEVERE_FLOOD',
    coordinates: const GeoCoordinates(latitude: 6.9235, longitude: 79.8550),
    geohash: 'tc3p17k',
    ward: 'Lowland Market Square',
    description: 'Flash flooding depth 0.85m. Water entering ground-floor businesses.',
    mediaUrl: 'assets/images/flood.png',
    status: 'PUBLISHED',
    dangerRadiusMeters: 250.0,
    verificationCount: 11,
    peopleAtRiskCount: 45,
    aiAnalysis: const AiAnalysisResult(
      imageConfidence: 0.91,
      hazardDetected: 'COMMERCIAL_FLOOD',
      isAuthentic: true,
      locationMatch: true,
      weatherSupport: true,
      clusterCount: 4,
      urgencyScore: 7.9,
      assignedStatus: 'PUBLISHED',
      reasoning: 'Drainage system backflow reported across 3 blocks.',
    ),
    createdAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 10)),
  ),
];

/// Global Live Hazard State Notifier
class HazardListNotifier extends Notifier<List<HazardModel>> {
  @override
  List<HazardModel> build() {
    final cached = LocalStorageService.getCachedHazards();
    if (cached.isNotEmpty) {
      return cached;
    }
    LocalStorageService.cacheHazards(defaultIncidentCatalog);
    return defaultIncidentCatalog;
  }

  /// Instantly prepend freshly submitted hazard report
  void addHazard(HazardModel hazard) {
    state = [hazard, ...state.where((h) => h.hazardId != hazard.hazardId)];
    LocalStorageService.cacheHazards(state);
  }

  /// Crowdsourced verification upvote by citizens
  void verifyHazard(String hazardId) {
    state = state.map((h) {
      if (h.hazardId == hazardId) {
        return h.copyWith(
          verificationCount: h.verificationCount + 1,
        );
      }
      return h;
    }).toList();
    LocalStorageService.cacheHazards(state);
  }

  /// Mark hazard cleared / resolved
  void resolveHazard(String hazardId) {
    state = state.map((h) {
      if (h.hazardId == hazardId) {
        return h.copyWith(status: 'RESOLVED_SAFE');
      }
      return h;
    }).toList();
    LocalStorageService.cacheHazards(state);
  }

  /// Replace or merge incoming network hazards
  void mergeHazards(List<HazardModel> incoming) {
    final existingIds = state.map((h) => h.hazardId).toSet();
    final newItems = incoming.where((h) => !existingIds.contains(h.hazardId)).toList();
    if (newItems.isNotEmpty) {
      state = [...newItems, ...state];
      LocalStorageService.cacheHazards(state);
    }
  }
}

final hazardListProvider = NotifierProvider<HazardListNotifier, List<HazardModel>>(() {
  return HazardListNotifier();
});

/// StreamProvider for streaming live hazards from Firestore
final liveHazardsProvider = StreamProvider<List<HazardModel>>((ref) {
  return FirebaseHazardService.streamLiveHazards();
});

/// Riverpod 3 Notifier for pending offline report count
class OfflineQueueNotifier extends Notifier<int> {
  @override
  int build() => LocalStorageService.pendingCount;

  void refresh() {
    state = LocalStorageService.pendingCount;
  }
}

final offlineQueueCountProvider = NotifierProvider<OfflineQueueNotifier, int>(() {
  return OfflineQueueNotifier();
});

/// Tracks whether first-time user onboarding has been completed
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => LocalStorageService.isOnboardingCompletedSync;

  Future<void> completeOnboarding() async {
    await LocalStorageService.setOnboardingCompleted(true);
    state = true;
  }

  Future<void> resetOnboarding() async {
    await LocalStorageService.setOnboardingCompleted(false);
    state = false;
  }
}

final onboardingCompletedProvider = NotifierProvider<OnboardingNotifier, bool>(() {
  return OnboardingNotifier();
});

/// Tracks whether the post-onboarding coach-mark overlay has been shown
class CoachMarkNotifier extends Notifier<bool> {
  @override
  bool build() => LocalStorageService.isCoachMarkCompletedSync;

  Future<void> markShown() async {
    await LocalStorageService.setCoachMarkCompleted(true);
    state = true;
  }
}

final coachMarkCompletedProvider = NotifierProvider<CoachMarkNotifier, bool>(() {
  return CoachMarkNotifier();
});

/// Single runtime toggle provider for 3D MapLibre vs 2D flutter_map fallback
final useMapLibre3DProvider = Provider<bool>((ref) => true);

/// Live Open-Meteo Weather & Sri Lanka Flood Basin Prediction Provider
final liveWeatherProvider = FutureProvider<LiveWeatherSnapshot>((ref) async {
  final locationAsync = ref.watch(currentLocationProvider);
  final coords = locationAsync.value ?? LocationService.defaultCoordinates;
  return OpenMeteoWeatherService.fetchLiveWeather(
    coords.latitude,
    coords.longitude,
  );
});

/// Riverpod 3 Notifier for AppLanguage (English / Sinhala / Tamil)
class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.en;

  void setLanguage(AppLanguage lang) {
    state = lang;
  }
}

final appLanguageProvider =
    NotifierProvider<AppLanguageNotifier, AppLanguage>(() {
  return AppLanguageNotifier();
});

final appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(appLanguageProvider));
});

/// GlobalKeys for one-time tutorial_coach_mark targets (Command Center & SOS)
final commandCenterCoachKey = GlobalKey(debugLabel: 'commandCenterCoach');
final sosButtonCoachKey = GlobalKey(debugLabel: 'sosButtonCoach');
