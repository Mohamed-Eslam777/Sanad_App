import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/core/services/tts_service.dart';

enum MapIntent { createRequest, navigate, whereAmI, unknown }

class MapCommand {
  final MapIntent intent;
  final String?   destination;
  final String    rawText;
  const MapCommand({required this.intent, this.destination, required this.rawText});
}

/// Always-listening voice command processor for the map screen.
/// Unknown intents are silently ignored — no TTS, no error, just restart.
class MapCommandListener {
  final _tts       = TtsService();
  final _assistant = SanadAssistantService();

  bool _isListening = false;
  bool get isActive => _isListening;

  /// Called when a recognized intent arrives — set from the screen
  void Function(MapCommand)? onCommand;
  /// Called when mic opens (true) or closes (false) — for UI indicator
  void Function(bool)? onListeningChanged;

  // ── Public API ────────────────────────────────────────────────────────────

  Future<void> startListening() async {
    if (_isListening) return;
    _isListening = true;

    await _tts.speak('وضع الاستماع نشط.');

    while (_isListening) {
      // Open mic
      onListeningChanged?.call(true);

      final text = await _assistant.recordAndTranscribe(
        maxDuration:        const Duration(seconds: 6),
        silenceDuration:    const Duration(milliseconds: 2000),
        silenceThresholdDb: -40.0,
      );

      // Close mic
      onListeningChanged?.call(false);

      if (!_isListening) break;

      // Parse and execute — unknown intents are silently dropped
      if (text != null && text.trim().isNotEmpty) {
        final command = _parseIntent(text.trim());
        if (command.intent != MapIntent.unknown) {
          onCommand?.call(command);
          await _executeIntent(command);
        }
        // MapIntent.unknown → do nothing, restart loop silently
      }

      // Battery optimization — brief pause before reopening mic
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  void stop() {
    _isListening = false;
    _assistant.stopRecording();
    onListeningChanged?.call(false);
  }

  // ── Intent parsing ────────────────────────────────────────────────────────

  MapCommand _parseIntent(String text) {
    final t = text.toLowerCase().trim();

    if (_matchesCreateRequest(t)) {
      return MapCommand(intent: MapIntent.createRequest, rawText: text);
    }
    if (_matchesNavigate(t)) {
      return MapCommand(
        intent: MapIntent.navigate,
        destination: _extractDestination(t),
        rawText: text,
      );
    }
    if (_matchesWhereAmI(t)) {
      return MapCommand(intent: MapIntent.whereAmI, rawText: text);
    }

    // No match — silent ignore
    return MapCommand(intent: MapIntent.unknown, rawText: text);
  }

  bool _matchesCreateRequest(String t) =>
      t.contains('طلب') || t.contains('مساعدة') ||
      t.contains('أريد عمل') || t.contains('ساعدني') ||
      t.contains('محتاج مساعدة');

  bool _matchesNavigate(String t) =>
      t.contains('وصلني') || t.contains('اذهب') ||
      t.contains('خذني') || t.contains('طريق إلى') ||
      t.contains('كيف أصل');

  bool _matchesWhereAmI(String t) =>
      t.contains('أين أنا') || t.contains('موقعي') ||
      t.contains('فين أنا') || t.contains('مكاني') ||
      t.contains('إحداثياتي');

  String? _extractDestination(String text) {
    const triggers = [
      'وصلني إلى', 'وصلني ل', 'وصلني',
      'اذهب إلى', 'اذهب ل',
      'خذني إلى', 'خذني ل',
      'طريق إلى', 'كيف أصل إلى',
    ];
    for (final trigger in triggers) {
      if (text.contains(trigger)) {
        final dest = text.replaceFirst(trigger, '').trim();
        return dest.isNotEmpty ? dest : null;
      }
    }
    return null;
  }

  // ── Intent execution ──────────────────────────────────────────────────────

  Future<void> _executeIntent(MapCommand command) async {
    switch (command.intent) {
      case MapIntent.createRequest:
        await _tts.speak('جاري فتح شاشة إنشاء الطلب.');
        // Actual navigation handled by onCommand callback in the screen

      case MapIntent.navigate:
        if (command.destination != null) {
          await _tts.speak('جاري فتح الخريطة للوصول إلى ${command.destination}.');
          await _openMapsNavigation(command.destination!);
        } else {
          await _tts.speak('قُل مثلاً: وصلني إلى القاهرة.');
        }

      case MapIntent.whereAmI:
        await _announceCurrentLocation();

      case MapIntent.unknown:
        break; // silent — never reached (filtered above)
    }
  }

  Future<void> _openMapsNavigation(String destination) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(destination)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _announceCurrentLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 8));

      await _tts.speak(
        'موقعك الحالي: خط العرض ${pos.latitude.toStringAsFixed(4)}, '
        'خط الطول ${pos.longitude.toStringAsFixed(4)}.',
      );
    } catch (_) {
      await _tts.speak('تعذّر تحديد موقعك الحالي.');
    }
  }
}
