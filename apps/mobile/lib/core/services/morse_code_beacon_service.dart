import 'dart:async';
import 'falcon_speech_bridge.dart';

/// Service that transmits standard Morse Code distress signals (e.g. S-O-S: `... --- ...`)
/// using the device camera LED flash / torch.
class MorseCodeBeaconService {
  static final MorseCodeBeaconService _instance = MorseCodeBeaconService._internal();
  factory MorseCodeBeaconService() => _instance;
  MorseCodeBeaconService._internal();

  bool _isActive = false;
  bool get isActive => _isActive;

  Timer? _loopTimer;

  // Timings in milliseconds (Standard Morse Code ratios: Dot = 1 unit, Dash = 3 units)
  static const int _dotMs = 200;
  static const int _dashMs = 600;
  static const int _symbolPauseMs = 200;
  static const int _letterPauseMs = 600;
  static const int _wordPauseMs = 1500;

  void Function(bool isTransmitting)? onStateChanged;

  Future<void> startSos() async {
    if (_isActive) return;
    _isActive = true;
    onStateChanged?.call(true);

    _runSosCycle();
  }

  Future<void> stopSos() async {
    _isActive = false;
    _loopTimer?.cancel();
    _loopTimer = null;
    await FalconSpeechBridge.setTorch(false);
    onStateChanged?.call(false);
  }

  Future<void> _runSosCycle() async {
    while (_isActive) {
      // 'S': 3 dots
      for (int i = 0; i < 3; i++) {
        if (!_isActive) break;
        await _pulse(_dotMs);
        await Future.delayed(const Duration(milliseconds: _symbolPauseMs));
      }
      if (!_isActive) break;
      await Future.delayed(const Duration(milliseconds: _letterPauseMs));

      // 'O': 3 dashes
      for (int i = 0; i < 3; i++) {
        if (!_isActive) break;
        await _pulse(_dashMs);
        await Future.delayed(const Duration(milliseconds: _symbolPauseMs));
      }
      if (!_isActive) break;
      await Future.delayed(const Duration(milliseconds: _letterPauseMs));

      // 'S': 3 dots
      for (int i = 0; i < 3; i++) {
        if (!_isActive) break;
        await _pulse(_dotMs);
        await Future.delayed(const Duration(milliseconds: _symbolPauseMs));
      }
      if (!_isActive) break;

      // Inter-SOS word gap
      await Future.delayed(const Duration(milliseconds: _wordPauseMs));
    }
    await FalconSpeechBridge.setTorch(false);
  }

  Future<void> _pulse(int durationMs) async {
    if (!_isActive) return;
    await FalconSpeechBridge.setTorch(true);
    await Future.delayed(Duration(milliseconds: durationMs));
    await FalconSpeechBridge.setTorch(false);
  }
}
