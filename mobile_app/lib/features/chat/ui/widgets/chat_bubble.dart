import 'package:just_audio/just_audio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/features/chat/data/models/chat_message.dart';

/// Renders a single chat message bubble (text or audio).
///
/// Handles alignment, avatar, and bubble styling. Delegates
/// content rendering to [ChatTextBubble] or [ChatAudioBubble].
class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final int currentUserId;
  final String? otherUserSelfiePath;

  const ChatBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    this.otherUserSelfiePath,
  });

  String _formatTime(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMe = message.senderId == currentUserId;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: cs.primary.withValues(alpha: 0.1),
              backgroundImage: otherUserSelfiePath != null
                  ? NetworkImage(ApiConstants.getUploadedFileUrl(
                      otherUserSelfiePath!))
                  : null,
              child: otherUserSelfiePath == null
                  ? Icon(Icons.person, color: cs.primary, size: 16)
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.72),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMe
                    ? cs.primary
                    : (Theme.of(context).cardTheme.color ?? cs.surface),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isMe ? 20 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 5,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: message.audioUrl != null
                  ? ChatAudioBubble(
                      audioUrl: message.audioUrl!,
                      isMe: isMe,
                      timestamp: _formatTime(message.timestamp),
                      isPending: message.isPending,
                      isRead: message.isRead,
                    )
                  : ChatTextBubble(
                      message: message.message,
                      isMe: isMe,
                      timestamp: _formatTime(message.timestamp),
                      isPending: message.isPending,
                      isRead: message.isRead,
                    ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Text bubble content
// ─────────────────────────────────────────────────────────────────────────────

class ChatTextBubble extends StatelessWidget {
  final String message;
  final bool isMe;
  final String timestamp;
  final bool isPending;
  final bool isRead;

  const ChatTextBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.timestamp,
    this.isPending = false,
    this.isRead = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: GoogleFonts.cairo(
              fontSize: 15,
              color: isMe ? Colors.white : cs.onSurface,
              height: 1.4),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              timestamp,
              style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: isMe
                      ? Colors.white70
                      : cs.onSurface.withValues(alpha: 0.5)),
            ),
            if (isPending) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.access_time,
                size: 14,
                color: isMe
                    ? Colors.white70
                    : cs.onSurface.withValues(alpha: 0.5),
              ),
            ] else if (isMe) ...[
              const SizedBox(width: 4),
              Icon(
                isRead ? Icons.done_all : Icons.check,
                size: 14,
                color: isRead ? Colors.blue[300] : Colors.white70,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Audio player bubble content
// ─────────────────────────────────────────────────────────────────────────────

class ChatAudioBubble extends StatefulWidget {
  final String audioUrl;
  final bool isMe;
  final String timestamp;
  final bool isPending;
  final bool isRead;

  const ChatAudioBubble({
    super.key,
    required this.audioUrl,
    required this.isMe,
    required this.timestamp,
    this.isPending = false,
    this.isRead = false,
  });

  @override
  State<ChatAudioBubble> createState() => _ChatAudioBubbleState();
}

class _ChatAudioBubbleState extends State<ChatAudioBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((s) {
      if (!mounted) return;
      final playing = s.playing &&
          s.processingState != ProcessingState.completed &&
          s.processingState != ProcessingState.idle;
      // Reset position when playback completes naturally.
      if (s.processingState == ProcessingState.completed) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      } else {
        setState(() => _isPlaying = playing);
      }
    });
    _player.durationStream.listen((d) {
      if (mounted) setState(() => _duration = d ?? Duration.zero);
    });
    _player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      // just_audio requires setting the source before playing.
      // Re-setting the URL each time is safe — just_audio caches internally.
      await _player.setUrl(widget.audioUrl);
      await _player.play();
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isPlaying = _isPlaying;
    final iconColor = widget.isMe ? Colors.white : cs.primary;
    final textColor = widget.isMe
        ? Colors.white70
        : cs.onSurface.withValues(alpha: 0.6);
    final sliderActive = widget.isMe ? Colors.white : cs.primary;
    final sliderInactive = widget.isMe
        ? Colors.white38
        : cs.onSurface.withValues(alpha: 0.2);
    final total = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _togglePlay,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: widget.isMe
                      ? Colors.white.withValues(alpha: 0.2)
                      : cs.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: iconColor,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12),
                      activeTrackColor: sliderActive,
                      inactiveTrackColor: sliderInactive,
                      thumbColor: sliderActive,
                      overlayColor: sliderActive.withValues(alpha: 0.2),
                    ),
                    child: Slider(
                      value: _position.inMilliseconds
                          .clamp(0, total)
                          .toDouble(),
                      min: 0,
                      max: total,
                      onChanged: (v) =>
                          _player.seek(Duration(milliseconds: v.toInt())),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_fmt(_position),
                            style: GoogleFonts.cairo(
                                fontSize: 10, color: textColor)),
                        Text(_fmt(_duration),
                            style: GoogleFonts.cairo(
                                fontSize: 10, color: textColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.timestamp,
                style: GoogleFonts.cairo(fontSize: 11, color: textColor)),
            if (widget.isPending) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.access_time,
                size: 14,
                color: textColor,
              ),
            ] else if (widget.isMe) ...[
              const SizedBox(width: 4),
              Icon(
                widget.isRead ? Icons.done_all : Icons.check,
                size: 14,
                color: widget.isRead ? Colors.blue[300] : textColor,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
