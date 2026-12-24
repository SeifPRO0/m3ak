import 'package:flutter/foundation.dart';
import '../tts_service.dart';

/// طبقة نطق صوتي عربية مخصصة لميزة كاميرا المكفوفين.
/// تعتمد على [TtsService] الحالي مع دعم حفظ آخر وصف، إيقاف النطق،
/// الإعلانات القصيرة (دون مسح آخر وصف)، والتعامل الآمن مع الأخطاء.
class BlindVoiceService {
  BlindVoiceService({
    this._onInit,
    this._onSpeak,
    this._onStop,
  });

  final Future<void> Function()? _onInit;
  final Future<void> Function(String text)? _onSpeak;
  final Future<void> Function()? _onStop;

  final TtsService _tts = TtsService();
  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);

  String _lastDescription = '';
  bool _initialized = false;

  /// آخر وصف مشهد تم نطقه (لا يُستبدل بالإعلانات القصيرة).
  String get lastDescription => _lastDescription;

  /// تهيئة محرك النطق العربي بأمان.
  Future<void> init() async {
    if (_initialized) return;
    try {
      if (_onInit != null) {
        await _onInit();
      } else {
        await _tts.init();
      }
      _initialized = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindVoiceService init error: $e');
      }
    }
  }

  /// نطق وصف مشهد وحفظه لإعادة القراءة لاحقاً.
  Future<void> speakDescription(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    _lastDescription = cleaned;
    await _speakInternal(cleaned);
  }

  /// نطق تنبيه أو حالة قصيرة دون استبدال آخر وصف محفوظ.
  Future<void> announce(String message) async {
    final cleaned = message.trim();
    if (cleaned.isEmpty) return;
    await _speakInternal(cleaned);
  }

  /// إعادة نطق آخر وصف محفوظ، أو تنبيه المستخدم إذا لم يوجد وصف بعد.
  Future<void> repeatLast() async {
    if (_lastDescription.isEmpty) {
      await announce('لا يوجد وصف سابق لإعادة قراءته بعد.');
      return;
    }
    await _speakInternal(_lastDescription);
  }

  /// إيقاف النطق فوراً بأمان.
  Future<void> stop() async {
    try {
      if (_onStop != null) {
        await _onStop();
      } else {
        await _tts.stop();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindVoiceService stop error: $e');
      }
    } finally {
      isSpeaking.value = false;
    }
  }

  Future<void> _speakInternal(String text) async {
    try {
      if (!_initialized) {
        await init();
      }
      isSpeaking.value = true;
      if (_onSpeak != null) {
        await _onSpeak(text);
      } else {
        await _tts.speak(text);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindVoiceService speak error: $e');
      }
    } finally {
      isSpeaking.value = false;
    }
  }

  void dispose() {
    isSpeaking.dispose();
  }
}
