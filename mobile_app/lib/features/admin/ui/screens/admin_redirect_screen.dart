import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shown to admin users after login.
///
/// The admin panel has moved to a dedicated Next.js web application.
/// This screen notifies admin users and offers a one-tap link to the web panel.
///
/// No BLoC is needed — this is a purely presentational [StatelessWidget].
class AdminRedirectScreen extends StatelessWidget {
  const AdminRedirectScreen({super.key});

  /// Web admin panel URL.
  ///
  /// Update this constant (or add `ADMIN_WEB_URL` to `assets/app_config.env`
  /// and read it via `AppConfig`) once the production URL is finalised.
  static const String _adminWebUrl = 'https://admin.sanad-app.com';

  Future<void> _launchAdminPanel(BuildContext context) async {
    final uri = Uri.parse(_adminWebUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذّر فتح الرابط. يرجى التحقق من الاتصال بالإنترنت.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Logo / icon ────────────────────────────────────────────
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    size: 64,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 32),

                // ── App name ───────────────────────────────────────────────
                Text(
                  'سند',
                  style: GoogleFonts.cairo(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Main message ───────────────────────────────────────────
                Text(
                  'لوحة التحكم متاحة على الويب فقط',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 12),

                // ── Subtitle ───────────────────────────────────────────────
                Text(
                  'يرجى تسجيل الدخول من خلال المتصفح',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    color: cs.onSurface.withValues(alpha: 0.6),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),

                // ── Launch button ──────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    key: const ValueKey('admin_open_web_button'),
                    onPressed: () => _launchAdminPanel(context),
                    icon: const Icon(Icons.open_in_browser_rounded),
                    label: Text(
                      'فتح لوحة التحكم',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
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
