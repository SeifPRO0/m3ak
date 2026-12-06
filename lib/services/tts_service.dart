import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'settings_manager.dart';

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final settings = await SettingsManager.loadSettings();

      // Configure Arabic language
      bool isArSaAvailable = false;
      try {
        final available = await _flutterTts.isLanguageAvailable("ar-SA");
        isArSaAvailable = available == true;
      } catch (_) {}

      if (isArSaAvailable) {
        await _flutterTts.setLanguage("ar-SA");
      } else {
        bool isArAvailable = false;
        try {
          final available = await _flutterTts.isLanguageAvailable("ar");
          isArAvailable = available == true;
        } catch (_) {}

        if (isArAvailable) {
          await _flutterTts.setLanguage("ar");
        } else {
          await _flutterTts.setLanguage("ar-SA");
        }
      }

      await _flutterTts.setPitch(settings.speechPitch);
      await _flutterTts.setSpeechRate(settings.speechRate);
      await _flutterTts.setVolume(1.0);

      _flutterTts.setErrorHandler((msg) {
        debugPrint("TtsService error: $msg");
      });

      _isInitialized = true;
    } catch (e) {
      debugPrint("TtsService init exception: $e");
    }
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    try {
      if (!_isInitialized) {
        await init();
      }
      final settings = await SettingsManager.loadSettings();
      await _flutterTts.setPitch(settings.speechPitch);
      await _flutterTts.setSpeechRate(settings.speechRate);
      await _flutterTts.setVolume(1.0);

      await _flutterTts.stop();
      await _flutterTts.speak(text.trim());
    } catch (e) {
      debugPrint("TtsService speak exception: $e");
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint("TtsService stop exception: $e");
    }
  }
}
