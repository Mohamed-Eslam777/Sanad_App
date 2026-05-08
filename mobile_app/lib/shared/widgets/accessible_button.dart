import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/services/tts_service.dart';

/// A button that announces its label via TTS when tapped.
/// Drop-in replacement for ElevatedButton / TextButton.
class AccessibleButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final EdgeInsets padding;
  final double borderRadius;
  final double fontSize;
  final bool outlined;

  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    this.borderRadius = 10,
    this.fontSize = 15,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
    );

    void handleTap() {
      TtsService().speak(label);
      onPressed?.call();
    }

    final child = icon != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.cairo(fontSize: fontSize, fontWeight: FontWeight.bold)),
            ],
          )
        : Text(label, style: GoogleFonts.cairo(fontSize: fontSize, fontWeight: FontWeight.bold));

    if (outlined) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: padding,
          shape: shape,
          foregroundColor: foregroundColor,
        ),
        onPressed: onPressed == null ? null : handleTap,
        child: child,
      );
    }

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: padding,
        shape: shape,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
      ),
      onPressed: onPressed == null ? null : handleTap,
      child: child,
    );
  }
}
