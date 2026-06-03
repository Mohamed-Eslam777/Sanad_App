import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:mobile_app/core/config/app_config.dart';
import 'package:mobile_app/core/services/request_service.dart';

/// Unified service for Distance Matrix, Text-to-Speech, and Speech-to-Text
class SanadAssistantService {
  static final SanadAssistantService _instance =
      SanadAssistantService._internal();
  factory SanadAssistantService() => _instance;
  SanadAssistantService._internal() {
    initTTS();
  }

  final AudioPlayer _player = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();

  // TTS configuration
  String _ttsLanguage = 'ar-EG';
  double _ttsSpeechRate = 0.5;
  double _ttsPitch = 1.0;
  double _ttsVolume = 1.0;

  /// Configure TTS settings for Egyptian Arabic dialect.
  /// Called automatically on construction; can be re-called to reset defaults.
  void initTTS() {
    _ttsLanguage = 'ar-EG';
    _ttsSpeechRate = 0.5;
    _ttsPitch = 1.0;
    _ttsVolume = 1.0;
    if (kDebugMode) {
      print('✅ TTS initialised — language: $_ttsLanguage, '
          'rate: $_ttsSpeechRate, pitch: $_ttsPitch, volume: $_ttsVolume');
    }
  }

  String get _apiKey => AppConfig.googleMapsApiKey;

  // ── 1. Distance Matrix ────────────────────────────────────────────────────

  /// Returns {distanceText, durationText} or null on failure
  Future<Map<String, String>?> calculateDistance({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/distancematrix/json'
        '?origins=$originLat,$originLng'
        '&destinations=$destLat,$destLng'
        '&language=ar'
        '&key=$_apiKey',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      final element = data['rows']?[0]?['elements']?[0];
      if (element == null || element['status'] != 'OK') return null;

      return {
        'distanceText': element['distance']['text'] as String,
        'durationText': element['duration']['text'] as String,
      };
    } catch (e) {
      if (kDebugMode) print('❌ Distance Matrix error: $e');
      return null;
    }
  }

  // ── 2. Text-to-Speech ─────────────────────────────────────────────────────

  /// Announce distance result in Arabic using Google TTS
  Future<void> announceDistance({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    final result = await calculateDistance(
      originLat: originLat,
      originLng: originLng,
      destLat: destLat,
      destLng: destLng,
    );

    if (result == null) {
      await speak('عذراً، لم أتمكن من حساب المسافة في الوقت الحالي.');
      return;
    }

    final text =
        'تبعد حالة المساعدة عنك مسافة ${result['distanceText']}، '
        'والوقت المتوقع للوصول ${result['durationText']}.';
    await speak(text);
  }

  /// Synthesize Arabic text and play it immediately
  Future<void> speak(String text) async {
    // ── Guard: invalid / placeholder API key ────────────────────────────
    if (_apiKey.isEmpty || _apiKey.contains('your_google')) {
      if (kDebugMode && !Platform.environment.containsKey('FLUTTER_TEST')) {
        debugPrint('⚠️ SanadAssistant TTS skipped — API key is missing or placeholder');
      }
      return;
    }

    try {
      final uri = Uri.parse(
          'https://texttospeech.googleapis.com/v1/text:synthesize?key=$_apiKey');

      // Apply speaking-rate and pitch from initTTS() config.
      // Google TTS speakingRate: 0.25–4.0 (1.0 = normal).
      // Our _ttsSpeechRate is 0.5 which maps directly to a slower, natural pace.
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'input': {'text': text},
          'voice': {
            'languageCode': _ttsLanguage,   // ar-EG — Egyptian Arabic dialect hint
            'ssmlGender': 'FEMALE',
          },
          'audioConfig': {
            'audioEncoding': 'MP3',
            'speakingRate': _ttsSpeechRate, // 0.5 — natural, unhurried pace
            'pitch': (_ttsPitch - 1.0) * 20, // Google uses semitones; 1.0 → 0.0
            'volumeGainDb': _ttsVolume == 1.0 ? 0.0 : (_ttsVolume - 1.0) * 6,
          },
        }),
      ).timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        debugPrint('🔊 TTS status: ${response.statusCode}');
        if (response.statusCode != 200) debugPrint('❌ TTS error: ${response.body}');
      }
      if (response.statusCode != 200) return;

      final audioContent = json.decode(response.body)['audioContent'] as String;

      await _player.stop();

      if (kIsWeb) {
        // Web: use base64 data URI directly — no file system needed
        await _player.setAudioSource(
          AudioSource.uri(Uri.parse('data:audio/mp3;base64,$audioContent')),
        );
      } else {
        // Mobile: write to temp file
        final audioBytes = base64Decode(audioContent);
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/sanad_tts.mp3');
        await file.writeAsBytes(audioBytes);
        await _player.setFilePath(file.path);
      }

      await _player.play();
    } catch (e) {
      if (kDebugMode) debugPrint('❌ TTS playback error: $e');
    }
  }

  /// Record voice and return transcribed Arabic text.
  /// Auto-stops after [maxDuration] or after [silenceDuration] of silence
  /// below [silenceThresholdDb].
  Future<String?> recordAndTranscribe({
    Duration maxDuration        = const Duration(seconds: 8),
    Duration silenceDuration    = const Duration(seconds: 2),
    double silenceThresholdDb   = -40.0,
  }) async {
    // STT not supported on Web (no file system / microphone API via this package)
    if (kIsWeb) {
      if (kDebugMode) print('⚠️ STT not available on Web');
      return null;
    }

    if (!await _recorder.hasPermission()) return null;

    try {
      final dir  = await getTemporaryDirectory();
      final path = '${dir.path}/sanad_stt.wav';

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );

      // ── Silence detection ──────────────────────────────────────────────
      DateTime? silenceStart;
      bool stopped = false;

      final amplitudeSub = _recorder.onAmplitudeChanged(
        const Duration(milliseconds: 200),
      ).listen((amp) {
        if (amp.current < silenceThresholdDb) {
          silenceStart ??= DateTime.now();
          if (DateTime.now().difference(silenceStart!) >= silenceDuration) {
            stopped = true;
          }
        } else {
          silenceStart = null;
        }
      });

      final deadline = DateTime.now().add(maxDuration);
      while (!stopped && DateTime.now().isBefore(deadline)) {
        await Future.delayed(const Duration(milliseconds: 200));
      }

      await amplitudeSub.cancel();
      await _recorder.stop();

      final audioBytes  = await File(path).readAsBytes();
      final base64Audio = base64Encode(audioBytes);

      final uri = Uri.parse(
          'https://speech.googleapis.com/v1/speech:recognize?key=$_apiKey');

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'config': {
            'encoding': 'LINEAR16',
            'sampleRateHertz': 16000,
            'languageCode': 'ar-EG',
            'model': 'default',
          },
          'audio': {'content': base64Audio},
        }),
      );

      if (response.statusCode != 200) {
        if (kDebugMode) print('❌ STT error: ${response.body}');
        return null;
      }

      final results = json.decode(response.body)['results'] as List?;
      if (results == null || results.isEmpty) return null;

      return results[0]['alternatives'][0]['transcript'] as String?;
    } catch (e) {
      if (kDebugMode) print('❌ STT error: $e');
      return null;
    }
  }

  /// Stop recording early
  Future<void> stopRecording() => _recorder.stop();

  /// Record voice, transcribe it, then submit as a help request in one call.
  /// Returns the created request ID on success, null on failure.
  Future<int?> recordAndSubmitRequest({
    required int userId,
    required double lat,
    required double lng,
    String location = '',
  }) async {
    final text = await recordAndTranscribe();
    if (text == null || text.trim().isEmpty) {
      await speak('لم أتمكن من فهم طلبك، يرجى المحاولة مرة أخرى.');
      return null;
    }

    final result = await RequestService().submitHelpRequest(
      userId: userId,
      lat: lat,
      lng: lng,
      text: text,
      location: location,
    );

    if (result.success) {
      await speak('تم إرسال طلبك بنجاح، سيتواصل معك متطوع قريباً.');
      return result.requestId;
    } else {
      await speak('حدث خطأ أثناء إرسال الطلب، يرجى المحاولة مرة أخرى.');
      return null;
    }
  }

  /// Release resources
  void dispose() {
    _player.dispose();
    _recorder.dispose();
  }
}
