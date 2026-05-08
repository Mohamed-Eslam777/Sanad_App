import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_app/core/services/tts_service.dart';

/// Global voice kill-switch.
/// Persisted across sessions. Stops any active TTS immediately on disable.
class VoiceProvider extends ChangeNotifier {
  bool _isEnabled = true;
  bool get isEnabled => _isEnabled;

  VoiceProvider() { _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _isEnabled = prefs.getBool('voice_enabled') ?? true;
    TtsService.setGlobalEnabled(_isEnabled); // sync on startup
    notifyListeners();
  }

  /// Toggle voice on/off. Stops active TTS immediately when disabling.
  Future<void> toggle() async {
    _isEnabled = !_isEnabled;
    TtsService.setGlobalEnabled(_isEnabled); // sync kill-switch
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_enabled', _isEnabled);
  }

  Future<void> setEnabled(bool value) async {
    if (_isEnabled == value) return;
    _isEnabled = value;
    TtsService.setGlobalEnabled(_isEnabled);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_enabled', _isEnabled);
  }
}
