import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_app/core/services/tts_service.dart';

// ── State ────────────────────────────────────────────────────────────────────

class VoiceState {
  final bool isEnabled;

  const VoiceState({required this.isEnabled});
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Global voice kill-switch — persisted across sessions.
///
/// Replaces [VoiceProvider]. Stopping any active TTS when voice is disabled
/// is handled identically to the old provider via [TtsService.setGlobalEnabled].
class VoiceCubit extends Cubit<VoiceState> {
  VoiceCubit() : super(const VoiceState(isEnabled: true)) {
    _load();
  }

  /// Convenience getter matching the old [VoiceProvider.isEnabled] API.
  bool get isEnabled => state.isEnabled;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('voice_enabled') ?? true;
    TtsService.setGlobalEnabled(enabled); // sync kill-switch on startup
    emit(VoiceState(isEnabled: enabled));
  }

  /// Toggles voice on/off. Stops active TTS immediately when disabling.
  Future<void> toggle() async {
    final next = !state.isEnabled;
    TtsService.setGlobalEnabled(next);
    emit(VoiceState(isEnabled: next));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_enabled', next);
  }

  /// Explicitly enables or disables voice. No-op if the value is unchanged.
  Future<void> setEnabled(bool value) async {
    if (state.isEnabled == value) return;
    TtsService.setGlobalEnabled(value);
    emit(VoiceState(isEnabled: value));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_enabled', value);
  }
}
