import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A large, high-contrast button designed for visually-impaired users.
///
/// Renders a full-width [ElevatedButton.icon] at 80 dp height with oversized
/// text and icon for maximum readability.
class AccessibilityActionButton extends StatelessWidget {
  const AccessibilityActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.textColor = Colors.white,
    super.key,
  });

  /// Button label — displayed in large Cairo font.
  final String label;

  /// Leading icon — displayed at 32 dp.
  final IconData icon;

  /// Background colour of the button.
  final Color color;

  /// Foreground colour for text and icon. Defaults to white.
  final Color textColor;

  /// Callback fired on tap.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 80,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 4,
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 32),
        label: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
