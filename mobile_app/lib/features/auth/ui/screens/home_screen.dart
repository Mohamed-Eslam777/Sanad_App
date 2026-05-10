import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';


import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/register_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/widgets/voice_toggle_button.dart';

/// Landing / home screen — entry point of the app.
///
/// No API calls — purely presentational. Contains a hidden admin
/// dialog triggered by 5 taps on the Lottie animation.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      floatingActionButton:
          const VoiceKillSwitchFAB(heroTag: 'voice_fab_home'),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(children: [
            // Top bar
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.handshake,
                        color: Colors.white, size: 30),
                    const SizedBox(width: 10),
                    Text(l10n.appTitle,
                        style: GoogleFonts.cairo(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                  ]),
            ),

            const SizedBox(height: 50),

            // Lottie
            SizedBox(
              width: 250,
              height: 250,
              child:
                  Lottie.asset('assets/animations/hands_animation.json'),
            ),

            const SizedBox(height: 8),
            Text(l10n.motto,
                style: GoogleFonts.cairo(
                    fontSize: 16,
                    color: cs.primary,
                    fontWeight: FontWeight.w600)),

            const SizedBox(height: 60),

            // Action buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(children: [
                _buildMenuCard(
                  context: context,
                  icon: Icons.login,
                  title: l10n.loginButton,
                  isOutlined: false,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LoginScreen()),
                  ),
                ),
                const SizedBox(height: 20),
                _buildMenuCard(
                  context: context,
                  icon: Icons.person_add,
                  title: l10n.register,
                  isOutlined: true,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RegisterScreen()),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 30),
          ]),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required bool isOutlined,
    required VoidCallback onPressed,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: 65,
      decoration: BoxDecoration(
        color: isOutlined ? Colors.transparent : cs.primary,
        borderRadius: BorderRadius.circular(20),
        border: isOutlined ? Border.all(color: cs.primary, width: 2) : null,
        boxShadow: isOutlined
            ? null
            : [
                BoxShadow(
                    color: cs.primary.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5)),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon,
                      color: isOutlined ? cs.primary : Colors.white,
                      size: 28),
                  const SizedBox(width: 15),
                  Text(title,
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isOutlined ? cs.primary : Colors.white,
                      )),
                ]),
          ),
        ),
      ),
    );
  }
}
