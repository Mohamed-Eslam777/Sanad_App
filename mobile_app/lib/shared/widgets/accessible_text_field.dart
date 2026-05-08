import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/core/services/tts_service.dart';

/// A TextFormField with a built-in mic button for Speech-to-Text.
/// When the mic is tapped, it records the user's voice and fills the field.
/// Also reads the label aloud when focused (for visual impairment support).
class AccessibleTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final int maxLines;
  final IconData? prefixIcon;

  const AccessibleTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.prefixIcon,
  });

  @override
  State<AccessibleTextField> createState() => _AccessibleTextFieldState();
}

class _AccessibleTextFieldState extends State<AccessibleTextField> {
  bool _isRecording = false;
  final SanadAssistantService _assistant = SanadAssistantService();

  Future<void> _startVoiceInput() async {
    if (_isRecording) return;

    // Announce what field we're filling
    await TtsService().speak('تحدث الآن لملء خانة ${widget.label}');
    await Future.delayed(const Duration(milliseconds: 800));

    setState(() => _isRecording = true);

    final text = await _assistant.recordAndTranscribe();

    if (mounted) {
      setState(() => _isRecording = false);
      if (text != null && text.trim().isNotEmpty) {
        widget.controller.text = text.trim();
        widget.onChanged?.call(text.trim());
        await TtsService().speak('تم إدخال: ${text.trim()}');
      } else {
        await TtsService().speak('لم أتمكن من فهم الكلام، حاول مرة أخرى');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        if (hasFocus) {
          // Read label when field is focused
          TtsService().speak(widget.label);
        }
      },
      child: TextFormField(
        controller: widget.controller,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        maxLines: widget.maxLines,
        validator: widget.validator,
        onChanged: widget.onChanged,
        style: GoogleFonts.cairo(),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          labelStyle: GoogleFonts.cairo(),
          hintStyle: GoogleFonts.cairo(),
          prefixIcon: widget.prefixIcon != null ? Icon(widget.prefixIcon) : null,
          // Mic button on the right
          suffixIcon: widget.obscureText
              ? null // Don't show mic on password fields
              : _isRecording
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.mic, color: Colors.deepPurple),
                      tooltip: 'إدخال صوتي',
                      onPressed: _startVoiceInput,
                    ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}
