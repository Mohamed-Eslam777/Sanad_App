import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:record/record.dart';

import 'package:mobile_app/core/utils/file_utils.dart';
import 'package:mobile_app/core/utils/temp_dir.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Chat input bar — text entry + push-to-talk audio recording.
///
/// Ephemeral audio recording state lives here since [AudioRecorder]
/// is tightly coupled to the widget lifecycle. Delegates the actual
/// sending to callbacks: [onSendText] and [onSendAudio].
class ChatInputField extends StatefulWidget {
  /// Whether a send/upload operation is in progress.
  final bool isSending;

  /// Called when the user taps send or submits the text field.
  final ValueChanged<String> onSendText;

  /// Called with the recorded audio file path (or blob URL on web).
  final ValueChanged<String> onSendAudio;

  const ChatInputField({
    super.key,
    required this.isSending,
    required this.onSendText,
    required this.onSendAudio,
  });

  @override
  State<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends State<ChatInputField> {
  final _controller = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _initRecorder();
  }

  Future<void> _initRecorder() async {
    try {
      if (kIsWeb) debugPrint('🎙️ Requesting Web Mic Permission...');
      await _recorder.hasPermission();
    } catch (e) {
      debugPrint('🎙️ Recorder init error: $e');
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ── Text send ─────────────────────────────────────────────────────────

  void _sendText() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.onSendText(text);
  }

  // ── Audio recording ───────────────────────────────────────────────────

  Future<void> _startRecording() async {
    try {
      debugPrint('🎙️ Starting record process...');
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        debugPrint('🎙️ No mic permission granted.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    AppLocalizations.of(context)!.micPermissionError,
                    style: GoogleFonts.cairo())),
          );
        }
        return;
      }

      String recordPath = '';
      if (!kIsWeb) {
        final dir = await getTempDirPath();
        recordPath =
            '$dir/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      }

      final config = kIsWeb
          ? const RecordConfig(
              encoder: AudioEncoder.opus,
              bitRate: 64000,
              sampleRate: 44100)
          : const RecordConfig(
              encoder: AudioEncoder.aacLc,
              bitRate: 64000,
              sampleRate: 44100);

      debugPrint('🎙️ _recorder.start called (kIsWeb=$kIsWeb)');
      await _recorder.start(config, path: recordPath);
      debugPrint('🎙️ Recording started successfully.');

      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });

      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      debugPrint('🎙️ Error starting recording: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${AppLocalizations.of(context)!.errorStartingRecord}: $e',
                style: GoogleFonts.cairo()),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  Future<void> _stopAndSend() async {
    _recordTimer?.cancel();
    final path = await _recorder.stop();

    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
    });

    if (path == null || path.isEmpty) return;

    // On native, discard very short taps (< 1 KB = accidental press)
    if (!kIsWeb) {
      final size = await getFileSize(path);
      if (size < 1000) return;
    }

    widget.onSendAudio(path);
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.cancel();
    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
    });
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? cs.surface,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2)),
        ],
      ),
      child: _isRecording ? _buildRecordingBar(cs) : _buildNormalBar(cs),
    );
  }

  Widget _buildNormalBar(ColorScheme cs) {
    final hasText = _controller.text.trim().isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(25),
            ),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.typeMessage,
                hintStyle: GoogleFonts.cairo(
                    color: cs.onSurface.withValues(alpha: 0.4)),
                border: InputBorder.none,
              ),
              style: GoogleFonts.cairo(),
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendText(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        widget.isSending
            ? Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: cs.primary, shape: BoxShape.circle),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                ),
              )
            : hasText
                ? GestureDetector(
                    onTap: _sendText,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                          color: cs.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.send,
                          color: Colors.white, size: 22),
                    ),
                  )
                : GestureDetector(
                    onTapDown: (_) => _startRecording(),
                    onTapUp: (_) => _stopAndSend(),
                    onTapCancel: () => _stopAndSend(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                          color: cs.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.mic,
                          color: Colors.white, size: 24),
                    ),
                  ),
      ],
    );
  }

  Widget _buildRecordingBar(ColorScheme cs) {
    return Row(
      children: [
        GestureDetector(
          onTap: _cancelRecording,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: cs.errorContainer, shape: BoxShape.circle),
            child: Icon(Icons.delete_outline,
                color: cs.onErrorContainer, size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                  color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const PulsingDot(),
                const SizedBox(width: 10),
                Text(AppLocalizations.of(context)!.recordingStatus,
                    style: GoogleFonts.cairo(
                        fontSize: 14, color: Colors.red[700])),
                const Spacer(),
                Text(
                  _formatDuration(_recordSeconds),
                  style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[700]),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: _stopAndSend,
          child: Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            child:
                const Icon(Icons.send, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Pulsing red dot for recording indicator
// ─────────────────────────────────────────────────────────────────────────────

class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key});

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _anim,
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
              color: Colors.red, shape: BoxShape.circle),
        ),
      );
}
