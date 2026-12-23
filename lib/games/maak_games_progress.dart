import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/tts_service.dart';

/// Offline progress & stars store for all 9 Ma'ak educational games.
class MaakGamesProgress extends ChangeNotifier {
  static final MaakGamesProgress instance = MaakGamesProgress._();
  MaakGamesProgress._();

  static const _prefix = 'maak_game_stars_';
  final Map<String, int> _stars = {};
  bool _loaded = false;

  bool soundEnabled = true;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_prefix)) {
          _stars[key.substring(_prefix.length)] = prefs.getInt(key) ?? 0;
        }
      }
      soundEnabled = prefs.getBool('maak_games_sound') ?? true;
    } catch (_) {
      // Safe fallback in environments without SharedPreferences
    }
    _loaded = true;
    notifyListeners();
  }

  int starsFor(String gameId) => _stars[gameId] ?? 0;

  int sectionStars(List<String> gameIds) =>
      gameIds.fold(0, (sum, id) => sum + starsFor(id));

  int get totalStars => _stars.values.fold(0, (sum, v) => sum + v);

  Future<void> saveStars(String gameId, int earned) async {
    final clamped = earned.clamp(0, 3);
    final current = _stars[gameId] ?? 0;
    if (clamped > current) {
      _stars[gameId] = clamped;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('$_prefix$gameId', clamped);
      } catch (_) {}
    }
  }

  Future<void> toggleSound() async {
    soundEnabled = !soundEnabled;
    if (!soundEnabled) {
      await stopSpeaking();
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('maak_games_sound', soundEnabled);
    } catch (_) {}
  }

  /// Safe Arabic TTS wrapper using the existing [TtsService].
  Future<void> speak(String text) async {
    if (!soundEnabled || text.trim().isEmpty) return;
    try {
      await TtsService().speak(text);
    } catch (_) {
      // Ignore TTS failures on headless / test environments
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await TtsService().stop();
    } catch (_) {}
  }
}
