import 'package:flutter/material.dart';

/// Service managing Extreme Crisis Battery Saver mode (OLED True Black, minimal refresh, telemetry throttling)
class PowerSaverService extends ChangeNotifier {
  static final PowerSaverService _instance = PowerSaverService._internal();
  factory PowerSaverService() => _instance;
  PowerSaverService._internal();

  bool _isUltraSaverActive = false;
  bool get isUltraSaverActive => _isUltraSaverActive;

  int _batteryPercent = 38;
  int get batteryPercent => _batteryPercent;

  int get estimatedHoursRemaining => _isUltraSaverActive ? 52 : 14;

  void toggleSaver() {
    _isUltraSaverActive = !_isUltraSaverActive;
    notifyListeners();
  }

  void setBattery(int percent) {
    _batteryPercent = percent;
    notifyListeners();
  }
}
