import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hazard_model.dart';

class LocalStorageService {
  static const String _onboardingKey = 'onboarding_done';
  static const String _coachMarkKey = 'coach_mark_done';
  static bool _onboardingCompleted = false;
  static bool _coachMarkCompleted = false;

  // In-memory persistent fallback queue for reports submitted while offline
  static final List<Map<String, dynamic>> _offlineQueue = [];
  static final List<HazardModel> _cachedHazards = [];

  /// Preloads persisted UI flags before runApp to avoid startup flicker
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingCompleted = prefs.getBool(_onboardingKey) ?? false;
      _coachMarkCompleted = prefs.getBool(_coachMarkKey) ?? false;
    } catch (e) {
      debugPrint('SharedPreferences init warning: $e');
    }
  }

  /// Synchronous cached getter for immediate startup routing
  static bool get isOnboardingCompletedSync => _onboardingCompleted;

  /// Synchronous cached getter for one-time coach mark overlay
  static bool get isCoachMarkCompletedSync => _coachMarkCompleted;

  /// Checks whether the user has already completed the first-time onboarding guide
  static Future<bool> hasCompletedOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingCompleted = prefs.getBool(_onboardingKey) ?? false;
      return _onboardingCompleted;
    } catch (e) {
      debugPrint('SharedPreferences read warning: $e');
      return _onboardingCompleted;
    }
  }

  /// Marks the first-time onboarding guide as completed (or resets if false)
  static Future<void> setOnboardingCompleted(bool completed) async {
    _onboardingCompleted = completed;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, completed);
    } catch (e) {
      debugPrint('SharedPreferences write warning: $e');
    }
  }

  /// Marks the post-onboarding coach mark tutorial as completed
  static Future<void> setCoachMarkCompleted(bool completed) async {
    _coachMarkCompleted = completed;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_coachMarkKey, completed);
    } catch (e) {
      debugPrint('SharedPreferences write warning: $e');
    }
  }

  /// Queues an offline incident report payload for background sync
  static Future<void> queueOfflineReport(Map<String, dynamic> reportData) async {
    reportData['queuedAt'] = DateTime.now().toIso8601String();
    _offlineQueue.add(reportData);
    debugPrint('Report queued offline. Total queued: ${_offlineQueue.length}');
  }

  /// Returns all queued offline reports
  static List<Map<String, dynamic>> getQueuedReports() {
    return List.unmodifiable(_offlineQueue);
  }

  /// Removes a synced report from the offline queue
  static void markReportSynced(String hazardId) {
    _offlineQueue.removeWhere((item) => item['hazardId'] == hazardId);
  }

  /// Returns count of pending offline reports
  static int get pendingCount => _offlineQueue.length;

  /// Cache active hazards locally for offline map display
  static void cacheHazards(List<HazardModel> hazards) {
    _cachedHazards.clear();
    _cachedHazards.addAll(hazards);
  }

  /// Retrieve cached hazards for zero-connectivity scenarios
  static List<HazardModel> getCachedHazards() {
    return List.unmodifiable(_cachedHazards);
  }

  /// Serializes offline cache to JSON
  static String exportCacheJson() {
    return jsonEncode({
      'queuedReports': _offlineQueue,
      'cachedCount': _cachedHazards.length,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
}
