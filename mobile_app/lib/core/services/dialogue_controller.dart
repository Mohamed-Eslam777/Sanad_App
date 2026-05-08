import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/core/services/tts_service.dart';

/// Dialogue phase — distinguishes answering from confirming
enum DialoguePhase { idle, askingQuestion, listeningAnswer, confirmingAnswer, listeningConfirm }

/// Result of a single confirmed dialogue turn
class DialogueResult {
  final bool confirmed;
  final String? value;
  const DialogueResult({required this.confirmed, this.value});
}

/// Controls a single ask → listen → confirm → branch cycle.
/// Used by VoiceFlowMixin for each form field.
class DialogueController {
  final TtsService            _tts       = TtsService();
  final SanadAssistantService _assistant = SanadAssistantService();

  DialoguePhase _phase = DialoguePhase.idle;
  DialoguePhase get phase => _phase;

  bool _cancelled = false;

  /// Ask [question], listen, confirm with user, return confirmed value.
  /// Returns null if cancelled or STT unavailable.
  Future<String?> askAndConfirm(String question, {int maxRetries = 3}) async {
    _cancelled = false;

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      if (_cancelled) return null;

      // ── 1. Ask ────────────────────────────────────────────────────────
      _phase = DialoguePhase.askingQuestion;
      await _tts.speak(question);
      if (_cancelled) return null;

      // ── 2. Countdown ──────────────────────────────────────────────────
      await _tts.speak('سجّل إجابتك بعد ثلاثة');
      await _tts.speak('اثنان');
      await _tts.speak('واحد');
      if (_cancelled) return null;

      // ── 3. Listen for answer ──────────────────────────────────────────
      _phase = DialoguePhase.listeningAnswer;
      final answer = await _assistant.recordAndTranscribe(
        maxDuration:        const Duration(seconds: 8),
        silenceDuration:    const Duration(seconds: 2, milliseconds: 500),
        silenceThresholdDb: -40.0,
      );

      if (_cancelled) return null;
      if (answer == null || answer.trim().isEmpty) {
        await _tts.speak('لم أسمع شيئاً، سأعيد السؤال.');
        continue;
      }

      // ── 4. Confirm ────────────────────────────────────────────────────
      _phase = DialoguePhase.confirmingAnswer;
      await _tts.speak('قلت: ${answer.trim()}. هل هذا صحيح؟ قُل نعم أو لا.');
      if (_cancelled) return null;

      // ── 5. Listen for confirmation ────────────────────────────────────
      _phase = DialoguePhase.listeningConfirm;
      final confirm = await _assistant.recordAndTranscribe(
        maxDuration:        const Duration(seconds: 5),
        silenceDuration:    const Duration(seconds: 2),
        silenceThresholdDb: -40.0,
      );

      if (_cancelled) return null;

      final confirmText = (confirm ?? '').toLowerCase().trim();

      if (_isYes(confirmText)) {
        _phase = DialoguePhase.idle;
        await _tts.speak('تم الحفظ.');
        return answer.trim();
      }

      if (_isNo(confirmText)) {
        await _tts.speak('حسناً، سأعيد السؤال.');
        continue; // retry same question
      }

      // Unclear confirmation — treat as yes to avoid infinite loop
      if (attempt == maxRetries - 1) {
        _phase = DialoguePhase.idle;
        return answer.trim();
      }

      await _tts.speak('لم أفهم. سأعيد السؤال.');
    }

    _phase = DialoguePhase.idle;
    return null;
  }

  bool _isYes(String t) =>
      t.contains('نعم') || t.contains('تمام') || t.contains('صح') ||
      t.contains('أيوه') || t.contains('yes') || t.contains('ok');

  bool _isNo(String t) =>
      t.contains('لا') || t.contains('أعد') || t.contains('غلط') ||
      t.contains('no') || t.contains('مش');

  void cancel() {
    _cancelled = true;
    _phase = DialoguePhase.idle;
  }
}
