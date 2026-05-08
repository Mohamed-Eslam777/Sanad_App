import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_state.dart';

/// Manages pure UI state for the visually-impaired landing screen.
///
/// Hardware integrations (TTS, microphone, SanadAssistantService) stay in the
/// UI layer because they depend on platform channels and [BuildContext].
/// The cubit only tracks logical transitions: idle → listening → navigating.
class AccessibilityCubit extends Cubit<AccessibilityState> {
  AccessibilityCubit() : super(const AccessibilityState());

  /// Update the cached voice-toggle value from [VoiceProvider].
  void setVoiceEnabled({required bool enabled}) {
    emit(state.copyWith(isVoiceEnabled: enabled));
  }

  /// Mark that voice navigation recording has started.
  void startListening() {
    emit(state.copyWith(status: AccessibilityStatus.listening));
  }

  /// Store the transcription result and transition to navigating.
  void finishListening(String? transcription) {
    emit(state.copyWith(
      status: AccessibilityStatus.navigating,
      transcribedText: transcription,
    ));
  }

  /// Return to idle after navigation (or unrecognised command).
  void resetToInitial() {
    emit(const AccessibilityState());
  }

  /// Surface an error to the UI.
  void setError(String message) {
    emit(state.copyWith(
      status: AccessibilityStatus.error,
      errorMessage: message,
    ));
  }

  /// Clear any transient error.
  void clearError() {
    emit(state.copyWith(clearError: true, status: AccessibilityStatus.initial));
  }
}
