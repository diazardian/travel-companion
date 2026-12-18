import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Free bilingual (Indonesian & English) voice assistant service using
/// native device Speech-to-Text and Text-to-Speech engines, with graceful
/// fallback in headless widget tests or unsupported platforms.
class VoiceService extends ChangeNotifier {
  FlutterTts? _tts;
  SpeechToText? _stt;

  bool _ttsInitialized = false;
  bool _sttAvailable = false;
  bool isListening = false;
  bool isSpeaking = false;
  bool autoSpeak = false;
  double speechRate = 0.50;
  String? speakingMessageId;
  String partialTranscript = '';

  Future<void> _ensureTts() async {
    if (_ttsInitialized) return;
    _ttsInitialized = true;
    try {
      final tts = FlutterTts();
      tts.setCompletionHandler(() {
        isSpeaking = false;
        speakingMessageId = null;
        notifyListeners();
      });
      tts.setCancelHandler(() {
        isSpeaking = false;
        speakingMessageId = null;
        notifyListeners();
      });
      tts.setErrorHandler((_) {
        isSpeaking = false;
        speakingMessageId = null;
        notifyListeners();
      });
      await tts.setSpeechRate(speechRate);
      await tts.setVolume(1.0);
      await tts.setPitch(1.0);
      _tts = tts;
    } catch (_) {
      _tts = null;
    }
  }

  Future<bool> _ensureStt() async {
    if (_stt != null) return _sttAvailable;
    try {
      final stt = SpeechToText();
      _sttAvailable = await stt.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            isListening = false;
            notifyListeners();
          }
        },
        onError: (_) {
          isListening = false;
          notifyListeners();
        },
      );
      _stt = stt;
      return _sttAvailable;
    } catch (_) {
      _sttAvailable = false;
      return false;
    }
  }

  void setAutoSpeak(bool enabled) {
    if (autoSpeak == enabled) return;
    autoSpeak = enabled;
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    speechRate = rate.clamp(0.3, 0.75);
    try {
      await _tts?.setSpeechRate(speechRate);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> speak({
    required String messageId,
    required String text,
    required String lang,
  }) async {
    await _ensureTts();
    final cleaned = text
        .replaceAll(RegExp(r'\*\*|__|`'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return;

    if (isSpeaking && speakingMessageId == messageId) {
      await stopSpeaking();
      return;
    }

    try {
      await _tts?.stop();
      final locale = lang == 'en' ? 'en-US' : 'id-ID';
      await _tts?.setLanguage(locale);
      await _tts?.setSpeechRate(speechRate);
      isSpeaking = true;
      speakingMessageId = messageId;
      notifyListeners();
      await _tts?.speak(cleaned);
    } catch (_) {
      isSpeaking = false;
      speakingMessageId = null;
      notifyListeners();
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts?.stop();
    } catch (_) {}
    isSpeaking = false;
    speakingMessageId = null;
    notifyListeners();
  }

  Future<bool> startListening({
    required String lang,
    required ValueChanged<String> onResult,
  }) async {
    await stopSpeaking();
    final ok = await _ensureStt();
    if (!ok || _stt == null) {
      isListening = false;
      notifyListeners();
      return false;
    }

    partialTranscript = '';
    isListening = true;
    notifyListeners();

    try {
      final localeId = lang == 'en' ? 'en_US' : 'id_ID';
      await _stt!.listen(
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          localeId: localeId,
        ),
        onResult: (result) {
          partialTranscript = result.recognizedWords;
          notifyListeners();
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            isListening = false;
            notifyListeners();
            onResult(result.recognizedWords.trim());
          }
        },
      );
      return true;
    } catch (_) {
      isListening = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _stt?.stop();
    } catch (_) {}
    isListening = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _tts?.stop();
    _stt?.stop();
    super.dispose();
  }
}
