import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/core/providers/voice_provider.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/core/services/tts_service.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_cubit.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_state.dart';
import 'package:mobile_app/features/accessibility/ui/widgets/accessibility_action_button.dart';
import 'package:mobile_app/features/accessibility/ui/widgets/voice_navigation_button.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/register_screen.dart';
import 'package:mobile_app/shared/widgets/voice_toggle_button.dart';

/// Dedicated screen for visually impaired users.
///
/// Large buttons, high contrast, auto-TTS on load, voice navigation.
///
/// Hardware-specific integrations ([TtsService], [SanadAssistantService],
/// microphone access) are kept here in the UI layer because they depend on
/// platform channels. Pure state transitions are delegated to
/// [AccessibilityCubit].
class VisuallyImpairedScreen extends StatefulWidget {
  const VisuallyImpairedScreen({super.key});

  @override
  State<VisuallyImpairedScreen> createState() => _VisuallyImpairedScreenState();
}

class _VisuallyImpairedScreenState extends State<VisuallyImpairedScreen> {
  final _tts = TtsService();
  final _assistant = SanadAssistantService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final voiceEnabled = context.read<VoiceProvider>().isEnabled;
      context
          .read<AccessibilityCubit>()
          .setVoiceEnabled(enabled: voiceEnabled);

      if (voiceEnabled) {
        await _tts.speak(
          'مرحباً بك في وضع ضعاف البصر. '
          'اضغط على زر تسجيل الدخول للدخول، '
          'أو زر إنشاء حساب للتسجيل. '
          'أو اضغط زر الميكروفون وقُل أمرك.',
        );
      }
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  // ── Voice navigation ────────────────────────────────────────────────────
  Future<void> _startVoiceNavigation() async {
    final cubit = context.read<AccessibilityCubit>();
    cubit.startListening();

    await _tts.speak('قُل: دخول، أو حساب جديد.');

    final text = await _assistant.recordAndTranscribe(
      maxDuration: const Duration(seconds: 6),
      silenceDuration: const Duration(seconds: 2),
      silenceThresholdDb: -40.0,
    );

    if (!mounted) return;
    cubit.finishListening(text);
  }

  // ── Command routing (side-effect, stays in UI) ──────────────────────────
  Future<void> _handleNavigation(String? transcription) async {
    final cubit = context.read<AccessibilityCubit>();
    final t = (transcription ?? '').toLowerCase();

    if (t.contains('دخول') || t.contains('دخلني') || t.contains('تسجيل')) {
      await _tts.speak('جاري فتح شاشة تسجيل الدخول.');
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } else if (t.contains('حساب') ||
        t.contains('جديد') ||
        t.contains('إنشاء')) {
      await _tts.speak('جاري فتح شاشة إنشاء الحساب.');
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RegisterScreen()),
        );
      }
    } else {
      await _tts.speak('لم أفهم. حاول مرة أخرى.');
    }

    cubit.resetToInitial();
  }

  // ── Build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      // Mute button — bottom-left
      floatingActionButton: const VoiceKillSwitchFAB(heroTag: 'voice_fab_vi'),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,

      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          'وضع ضعاف البصر',
          style: GoogleFonts.cairo(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: const [VoiceToggleButton()],
      ),

      body: BlocConsumer<AccessibilityCubit, AccessibilityState>(
        listener: (context, state) {
          if (state.status == AccessibilityStatus.navigating) {
            _handleNavigation(state.transcribedText);
          }
        },
        builder: (context, state) {
          final isListening =
              state.status == AccessibilityStatus.listening;

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App icon
                const Icon(Icons.accessibility_new,
                    size: 80, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  'سند',
                  style: GoogleFonts.cairo(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'معاً.. لغدٍ أفضل',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 60),

                // Login button — large
                AccessibilityActionButton(
                  label: 'تسجيل الدخول',
                  icon: Icons.login,
                  color: const Color(0xFF008080),
                  onTap: () async {
                    final nav = Navigator.of(context);
                    await _tts.speak('تسجيل الدخول');
                    if (mounted) {
                      nav.push(MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ));
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Register button — large
                AccessibilityActionButton(
                  label: 'إنشاء حساب',
                  icon: Icons.person_add,
                  color: Colors.white,
                  textColor: Colors.black,
                  onTap: () async {
                    final nav = Navigator.of(context);
                    await _tts.speak('إنشاء حساب جديد');
                    if (mounted) {
                      nav.push(MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ));
                    }
                  },
                ),
                const SizedBox(height: 40),

                // Voice navigation button
                VoiceNavigationButton(
                  isListening: isListening,
                  onTap: _startVoiceNavigation,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
