import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_app/core/providers/voice_provider.dart';
import 'package:mobile_app/core/services/dialogue_controller.dart';
import 'package:mobile_app/core/services/tts_service.dart';

// ── State machine enum ────────────────────────────────────────────────────────
enum VoiceState { idle, speakingQuestion, speakingCountdown, listening, confirming, done }

/// A question definition for [VoiceFlowMixin.runVoiceForm].
class VoiceQuestion {
  final String question;
  final TextEditingController controller;
  final void Function(String)? onFilled;

  const VoiceQuestion({
    required this.question,
    required this.controller,
    this.onFilled,
  });
}

/// Add to any [State] to get a strict sequential voice-guided form
/// with ask → listen → confirm → branch logic per field.
mixin VoiceFlowMixin<T extends StatefulWidget> on State<T> {
  final TtsService         _tts        = TtsService();
  final DialogueController _dialogue   = DialogueController();

  VoiceState _voiceState      = VoiceState.idle;
  String     _currentQuestion = '';

  VoiceState get voiceState         => _voiceState;
  bool       get isVoiceFlowRunning => _voiceState != VoiceState.idle &&
                                       _voiceState != VoiceState.done;
  String     get currentQuestion    => _currentQuestion;

  String get pageTitle        => '';
  String get pageInstructions => '';

  bool get _voiceEnabled {
    try { return context.read<VoiceProvider>().isEnabled; }
    catch (_) { return false; }
  }

  @override
  void initState() {
    super.initState();
    if (pageTitle.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _voiceEnabled) _tts.speak('$pageTitle. $pageInstructions');
      });
    }
  }

  void _setVoiceState(VoiceState s, [String q = '']) {
    if (!mounted) return;
    setState(() { _voiceState = s; _currentQuestion = q; });
  }

  /// Run the full sequential voice form with confirmation per field.
  Future<void> runVoiceForm(List<VoiceQuestion> questions) async {
    if (isVoiceFlowRunning) { await stopVoiceFlow(); return; }
    if (!_voiceEnabled) return;

    _setVoiceState(VoiceState.speakingQuestion, 'جاري التحضير...');
    await _tts.speak('سنبدأ الآن في جمع بياناتك صوتياً مع تأكيد كل إجابة. استعد.');

    for (final q in questions) {
      if (!isVoiceFlowRunning || !mounted) break;

      // ── Ask + confirm loop (handled by DialogueController) ────────────
      _setVoiceState(VoiceState.speakingQuestion, q.question);

      // Mirror dialogue phase into VoiceState for UI
      final result = await _runWithStateSync(q.question);

      if (!mounted) break;

      if (result != null) {
        q.controller.text = result;
        q.onFilled?.call(result);
        if (mounted) setState(() {});
      } else {
        _setVoiceState(VoiceState.speakingQuestion, 'تخطي الحقل');
        await _tts.speak('تم تخطي هذا الحقل، يمكنك ملؤه يدوياً.');
      }

      await Future.delayed(const Duration(milliseconds: 600));
    }

    if (mounted) {
      _setVoiceState(VoiceState.done);
      await _tts.speak('انتهى الإدخال الصوتي. راجع بياناتك واضغط التالي.');
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) _setVoiceState(VoiceState.idle);
    }
  }

  /// Runs DialogueController.askAndConfirm while syncing phase → VoiceState
  Future<String?> _runWithStateSync(String question) async {
    // Poll dialogue phase and mirror to VoiceState
    String? result;
    final future = _dialogue.askAndConfirm(question).then((r) => result = r);

    // Poll every 200ms to sync phase
    while (result == null && _dialogue.phase != DialoguePhase.idle) {
      if (!mounted || !isVoiceFlowRunning) { _dialogue.cancel(); break; }
      _syncPhase(_dialogue.phase, question);
      await Future.delayed(const Duration(milliseconds: 200));
    }

    await future;
    return result;
  }

  void _syncPhase(DialoguePhase p, String q) {
    final s = switch (p) {
      DialoguePhase.askingQuestion   => VoiceState.speakingQuestion,
      DialoguePhase.listeningAnswer  => VoiceState.listening,
      DialoguePhase.confirmingAnswer => VoiceState.confirming,
      DialoguePhase.listeningConfirm => VoiceState.listening,
      _                              => VoiceState.idle,
    };
    _setVoiceState(s, q);
  }

  Future<void> stopVoiceFlow() async {
    _dialogue.cancel();
    _setVoiceState(VoiceState.idle);
    await _tts.stop();
  }
}
