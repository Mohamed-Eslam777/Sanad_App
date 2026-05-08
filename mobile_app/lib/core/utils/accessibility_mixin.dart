import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_app/core/services/tts_service.dart';

mixin AccessibilityMixin<T extends StatefulWidget> on State<T> {
  String get screenAnnouncement;

  @override
  void initState() {
    super.initState();
    // Chrome blocks autoplay — only announce on non-web platforms automatically.
    // On Web, TTS is triggered by user interaction (first tap/button press).
    if (!kIsWeb) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) TtsService().speak(screenAnnouncement);
      });
    }
  }
}
