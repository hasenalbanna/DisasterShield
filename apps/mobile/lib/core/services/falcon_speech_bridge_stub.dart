import 'package:flutter/services.dart';

/// Native mobile speech recognition, text-to-speech, and emergency siren alarm bridge (Android / iOS)
class FalconSpeechBridge {
  static const MethodChannel _channel = MethodChannel('com.falcon.disastershield/falcon_speech');

  static Function(String transcript)? _activeOnResult;
  static Function(String error)? _activeOnError;
  static bool _handlerInitialized = false;

  static void _initHandler() {
    if (_handlerInitialized) return;
    _handlerInitialized = true;

    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onSpeechResult':
          final transcript = call.arguments as String? ?? '';
          _activeOnResult?.call(transcript);
          break;
        case 'onPartialResult':
          // Optionally handle partial live streaming transcription
          break;
        case 'onSpeechError':
          final error = call.arguments as String? ?? 'Voice recognition failed';
          _activeOnError?.call(error);
          break;
      }
    });
  }

  static bool get isSupported => true;

  static void speak(String text) {
    try {
      _channel.invokeMethod('speak', {'text': text});
    } catch (_) {}
  }

  static bool listen({
    required Function(String transcript) onResult,
    required Function(String error) onError,
  }) {
    try {
      _initHandler();
      _activeOnResult = onResult;
      _activeOnError = onError;
      _channel.invokeMethod('listen');
      return true;
    } catch (e) {
      onError(e.toString());
      return false;
    }
  }

  static void stopListening() {
    try {
      _channel.invokeMethod('stopListening');
    } catch (_) {}
  }

  static void playAlarm() {
    try {
      _channel.invokeMethod('playAlarm');
    } catch (_) {}
  }

  static void stopAlarm() {
    try {
      _channel.invokeMethod('stopAlarm');
    } catch (_) {}
  }

  static Future<bool> launchWhatsApp({required String phone, required String text}) async {
    try {
      final result = await _channel.invokeMethod<bool>('launchWhatsApp', {
        'phone': phone,
        'text': text,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> launchDialer(String number) async {
    try {
      final result = await _channel.invokeMethod<bool>('launchDialer', {
        'number': number,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setTorch(bool enable) async {
    try {
      await _channel.invokeMethod('setTorch', {'enable': enable});
    } catch (_) {}
  }

  static Future<void> playK9Whistle() async {
    try {
      await _channel.invokeMethod('playK9Whistle');
    } catch (_) {}
  }

  static Future<void> stopK9Whistle() async {
    try {
      await _channel.invokeMethod('stopK9Whistle');
    } catch (_) {}
  }
}
