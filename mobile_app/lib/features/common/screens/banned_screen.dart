import 'package:flutter/material.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';

class BannedScreen extends StatelessWidget {
  const BannedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.red.withValues(alpha: 0.05),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.block, size: 100, color: Colors.red),
                ),
                const SizedBox(height: 40),

                Text(
                  AppLocalizations.of(context)!.bannedTitle,
                  style: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.red[800]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color ?? cs.surface,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.bannedDetail,
                    style: GoogleFonts.cairo(fontSize: 18, color: cs.onSurface.withValues(alpha: 0.8), height: 1.8),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 40),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.orange, size: 24),
                      const SizedBox(width: 12),
                       Expanded(
                        child: Text(
                          AppLocalizations.of(context)!.supportContact,
                          style: GoogleFonts.cairo(fontSize: 14, color: Colors.orange[900]),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: cs.outline.withValues(alpha: 0.5), width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                    child: Text(
                      AppLocalizations.of(context)!.backToLogin,
                      style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: cs.onSurface.withValues(alpha: 0.7)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}