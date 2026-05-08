import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Animated circular microphone button for voice navigation.
///
/// Displays a pulsing glow when [isListening] is `true` to provide visual
/// feedback during speech recording.
class VoiceNavigationButton extends StatelessWidget {
  const VoiceNavigationButton({
    required this.isListening,
    required this.onTap,
    super.key,
  });

  /// Whether the microphone is currently recording.
  final bool isListening;

  /// Callback fired when the button is tapped (ignored while listening).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: isListening ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isListening ? Colors.green : Colors.deepPurple,
              boxShadow: [
                BoxShadow(
                  color: (isListening ? Colors.green : Colors.deepPurple)
                      .withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Icon(
              isListening ? Icons.graphic_eq : Icons.mic,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isListening ? 'جاري الاستماع...' : 'اضغط للتنقل بصوتك',
          style: GoogleFonts.cairo(color: Colors.white70, fontSize: 14),
        ),
      ],
    );
  }
}
