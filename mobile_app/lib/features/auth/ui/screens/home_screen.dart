import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import 'package:mobile_app/core/config/app_config.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_dashboard_screen.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  int _secretTapCount = 0;

  void _showAdminDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        String enteredPassword = '';
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(25),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26,
                    blurRadius: 15,
                    offset: Offset(0, 10)),
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.admin_panel_settings,
                    size: 50, color: cs.primary),
              ),
              const SizedBox(height: 15),
              Text(l10n.adminDialogTitle,
                  style: GoogleFonts.cairo(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: cs.primary)),
              const SizedBox(height: 8),
              Text(l10n.adminDialogHint,
                  style: GoogleFonts.cairo(
                      color: cs.onSurface.withValues(alpha: 0.6),
                      fontSize: 14)),
              const SizedBox(height: 25),
              TextField(
                obscureText: true,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: l10n.adminDialogPlaceholder,
                  prefixIcon: Icon(Icons.lock_outline, color: cs.primary),
                ),
                onChanged: (val) => enteredPassword = val,
              ),
              const SizedBox(height: 30),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      side: BorderSide(
                          color: cs.outline.withValues(alpha: 0.5)),
                    ),
                    onPressed: () {
                      _secretTapCount = 0;
                      Navigator.pop(context);
                    },
                    child: Text(l10n.cancel,
                        style: GoogleFonts.cairo(
                            color: cs.onSurface.withValues(alpha: 0.7),
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (enteredPassword == AppConfig.adminPassword) {
                        _secretTapCount = 0;
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => BlocProvider(
                                create: (_) => AdminDashboardCubit(
                                  repository: locator<AdminRepository>(),
                                ),
                                child: const AdminDashboardScreen(),
                              )),
                        );
                      } else {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(l10n.errorInvalidPassword),
                              backgroundColor: Colors.red),
                        );
                      }
                    },
                    child: Text(l10n.enterButton,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                  ),
                ),
              ]),
            ]),
          ),
        );
      },
    );
  }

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

            // Lottie + secret tap
            GestureDetector(
              onTap: () {
                _secretTapCount++;
                if (_secretTapCount >= 5) {
                  _showAdminDialog();
                  _secretTapCount = 0;
                }
              },
              child: SizedBox(
                width: 250,
                height: 250,
                child:
                    Lottie.asset('assets/animations/hands_animation.json'),
              ),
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
