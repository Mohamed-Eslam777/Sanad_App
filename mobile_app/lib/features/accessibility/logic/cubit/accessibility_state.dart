import 'package:equatable/equatable.dart';

/// Status of the accessibility feature screen.
enum AccessibilityStatus { initial, listening, navigating, error }

/// Pure data state for the visually-impaired landing screen.
///
/// Hardware-specific side-effects (TTS, microphone) remain in the UI layer;
/// this class tracks only the logical state the cubit can reason about.
class AccessibilityState extends Equatable {
  const AccessibilityState({
    this.status = AccessibilityStatus.initial,
    this.isVoiceEnabled = false,
    this.transcribedText,
    this.errorMessage,
  });

  /// Current screen status.
  final AccessibilityStatus status;

  /// Whether the global voice toggle is on.
  final bool isVoiceEnabled;

  /// Last text returned from speech-to-text (nullable).
  final String? transcribedText;

  /// User-facing error message (nullable).
  final String? errorMessage;

  AccessibilityState copyWith({
    AccessibilityStatus? status,
    bool? isVoiceEnabled,
    String? transcribedText,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AccessibilityState(
      status: status ?? this.status,
      isVoiceEnabled: isVoiceEnabled ?? this.isVoiceEnabled,
      transcribedText: transcribedText ?? this.transcribedText,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        isVoiceEnabled,
        transcribedText,
        errorMessage,
      ];
}
