import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/foundation.dart';

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;

  Future<bool> init() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) => debugPrint('Voice Status: $status'),
        onError: (error) => debugPrint('Voice Error: $error'),
      );
      return _isAvailable;
    } catch (e) {
      debugPrint("Voice Init Error: $e");
      return false;
    }
  }

  Future<void> startListening({
    required Function(String) onResult, 
    required Function(bool) onListeningChanged
  }) async {
    if (!_isAvailable) {
      bool initialised = await init();
      if (!initialised) return;
    }

    onListeningChanged(true);
    _speech.listen(
      onResult: (val) => onResult(val.recognizedWords),
      localeId: 'tr_TR', // Türkçe dinle
      cancelOnError: true,
      partialResults: true,
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
    ).whenComplete(() => onListeningChanged(false));
  }

  Future<void> stopListening() async {
    await _speech.stop();
  }
}
