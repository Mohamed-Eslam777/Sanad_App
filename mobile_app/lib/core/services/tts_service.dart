import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mobile_app/core/config/app_config.dart';

/// Global Text-to-Speech service with kill-switch support.
/// Call [TtsService.setGlobalEnabled] to mute/unmute from anywhere.
class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final AudioPlayer _player = AudioPlayer();

  /// Global kill-switch — set by VoiceProvider.toggle()
  static bool _globalEnabled = true;
  static void setGlobalEnabled(bool value) {
    _globalEnabled = value;
    if (!value) _instance._player.stop();
  }

  // ── Debounce / re-entrancy guards ────────────────────────────────────
  bool _isSpeaking = false;
  String? _lastSpokenText;
  DateTime? _lastSpokeAt;
  static const _debounceDuration = Duration(seconds: 2);

  /// Speaks [text] and awaits full playback.
  /// Silently returns if voice is globally disabled, the API key is a
  /// placeholder, or the same text was spoken within the debounce window.
  Future<void> speak(String text) async {
    if (!_globalEnabled) return;
    if (text.trim().isEmpty) return;

    // ── Guard: invalid / placeholder API key ────────────────────────────
    final apiKey = AppConfig.googleMapsApiKey;
    if (apiKey.isEmpty || apiKey.contains('your_google')) {
      if (kDebugMode && !Platform.environment.containsKey('FLUTTER_TEST')) {
        debugPrint('⚠️ TTS skipped — API key is missing or placeholder');
      }
      return;
    }

    // ── Guard: debounce duplicate text ──────────────────────────────────
    final now = DateTime.now();
    if (_lastSpokenText == text.trim() &&
        _lastSpokeAt != null &&
        now.difference(_lastSpokeAt!) < _debounceDuration) {
      return;
    }

    // ── Guard: already speaking ─────────────────────────────────────────
    if (_isSpeaking) return;

    _isSpeaking = true;
    _lastSpokenText = text.trim();
    _lastSpokeAt = now;

    try {
      final uri = Uri.parse(
        'https://texttospeech.googleapis.com/v1/text:synthesize'
        '?key=$apiKey',
      );

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'input': {'text': text},
          'voice': {
            'languageCode': 'ar-XA',
            'ssmlGender': 'MALE',
          },
          'audioConfig': {'audioEncoding': 'MP3'},
        }),
      ).timeout(const Duration(seconds: 10));

      // Re-check after async gap
      if (!_globalEnabled) return;
      if (response.statusCode != 200) {
        if (kDebugMode) debugPrint('❌ TTS HTTP error: ${response.statusCode}');
        return;
      }

      final audioContent = json.decode(response.body)['audioContent'] as String;

      await _player.stop();
      if (!_globalEnabled) return;

      if (kIsWeb) {
        await _player.setAudioSource(
          AudioSource.uri(Uri.parse('data:audio/mp3;base64,$audioContent')),
        );
      } else {
        final bytes = base64Decode(audioContent);
        final dir   = await getTemporaryDirectory();
        final file  = File('${dir.path}/sanad_tts.mp3');
        await file.writeAsBytes(bytes);
        await _player.setFilePath(file.path);
      }

      if (!_globalEnabled) return;
      await _player.play();
      await _player.playerStateStream.firstWhere(
        (s) => s.processingState == ProcessingState.completed ||
               s.processingState == ProcessingState.idle,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('❌ TTS error: $e');
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> stop() async => _player.stop();
  void dispose() => _player.dispose();
}
