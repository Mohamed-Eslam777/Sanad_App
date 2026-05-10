import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/providers/locale_provider.dart';
import 'package:mobile_app/core/providers/theme_provider.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/navigation/app_router.dart';
import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_cubit.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_state.dart';
import 'package:mobile_app/features/profile/ui/widgets/language_button.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/user_model.dart';

/// Profile settings screen — lets the user update phone, password, selfie,
/// toggle dark mode and language, or delete their account.
///
/// All business logic is delegated to [ProfileSettingsCubit].
/// This widget only manages ephemeral UI state (text controllers,
/// password visibility toggles, picked image preview).
class ProfileSettingsScreen extends StatefulWidget {
  final UserModel user;

  const ProfileSettingsScreen({super.key, required this.user});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  XFile? _selectedXFile;
  Uint8List? _webImage;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _phoneController.text = widget.user.phone;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── Image picker (ephemeral UI concern) ─────────────────────────────

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _webImage = bytes;
        _selectedXFile = image;
      });
    }
  }

  // ── Cubit dispatchers ───────────────────────────────────────────────

  void _onSave() {
    context.read<ProfileSettingsCubit>().updateProfile(
          userId: widget.user.id,
          currentPhone: widget.user.phone,
          newPhone: _phoneController.text,
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
          selfieFile: _selectedXFile,
        );
  }

  Future<void> _onDeleteAccount() async {
    final l10n = AppLocalizations.of(context)!;

    final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              l10n.deleteAccountConfirmTitle,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            content: Text(l10n.deleteAccountConfirmMessage,
                style: GoogleFonts.cairo()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel,
                    style: GoogleFonts.cairo(color: Colors.grey[700])),
              ),
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.yesDelete,
                    style: GoogleFonts.cairo(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm || !mounted) return;
    context.read<ProfileSettingsCubit>().deleteAccount(userId: widget.user.id);
  }

  Future<void> _onLogout() async {
    await locator<AuthRepository>().logout();
    if (!mounted) return;
    context.go(AppRouter.login);
  }

  // ── Helper widgets ──────────────────────────────────────────────────

  Widget _settingsCard({required Widget child}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? cs.surface,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionHeader(IconData icon, String label) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: cs.primary, size: 24),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: cs.primary,
          ),
        ),
      ],
    );
  }

  // ── Section builders ────────────────────────────────────────────────

  Widget _buildLanguageSection() {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = context.watch<LocaleProvider>();

    return _settingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(Icons.language, l10n.languageLabel),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: LanguageButton(
                  label: l10n.arabic,
                  isSelected: localeProvider.isArabic,
                  onTap: () => context
                      .read<LocaleProvider>()
                      .setLocale(const Locale('ar')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LanguageButton(
                  label: l10n.english,
                  isSelected: !localeProvider.isArabic,
                  onTap: () => context
                      .read<LocaleProvider>()
                      .setLocale(const Locale('en')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDarkModeSection() {
    final themeProvider = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return _settingsCard(
      child: Row(
        children: [
          Icon(
            themeProvider.isDark ? Icons.dark_mode : Icons.light_mode,
            color: cs.primary,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              themeProvider.isDark ? l10n.darkMode : l10n.lightMode,
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: cs.primary,
              ),
            ),
          ),
          Switch.adaptive(
            value: themeProvider.isDark,
            activeThumbColor: cs.primary,
            onChanged: (val) => context.read<ThemeProvider>().setDark(val),
          ),
        ],
      ),
    );
  }

  // ── Error message resolver ──────────────────────────────────────────

  String _resolveError(String? key) {
    final l10n = AppLocalizations.of(context)!;
    return switch (key) {
      'invalid_phone' => l10n.errorPhoneInvalid,
      'password_too_short' => l10n.errorPasswordMin,
      'password_mismatch' => l10n.errorPasswordMismatch,
      'connection_error' => l10n.errorConnection,
      'profile_update_failed' => l10n.profileUpdateFailed,
      'delete_account_failed' => l10n.deleteAccountFailed,
      _ => key ?? l10n.profileUpdateFailed,
    };
  }

  // ── Build ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<ProfileSettingsCubit, ProfileSettingsState>(
      listener: (context, state) {
        switch (state.status) {
          case ProfileSettingsStatus.success:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(l10n.profileUpdated,
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.green,
            ));
            _passwordController.clear();
            _confirmPasswordController.clear();
            setState(() {
              _selectedXFile = null;
              _webImage = null;
            });
            context.read<ProfileSettingsCubit>().resetStatus();
            Navigator.pop(context);

          case ProfileSettingsStatus.failure:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(_resolveError(state.errorMessage),
                  style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
            ));
            context.read<ProfileSettingsCubit>().resetStatus();

          case ProfileSettingsStatus.accountDeleted:
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );

          case ProfileSettingsStatus.initial:
          case ProfileSettingsStatus.loading:
            break;
        }
      },
      builder: (context, state) {
        final isLoading = state.status == ProfileSettingsStatus.loading;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.profileSettings,
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold, color: Colors.white),
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Profile Picture ──────────────────────────────────
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 70,
                        backgroundColor:
                            cs.primary.withValues(alpha: 0.1),
                        backgroundImage: (widget.user.selfiePath != null &&
                                _webImage == null)
                            ? NetworkImage(ApiConstants.getUploadedFileUrl(
                                widget.user.selfiePath!))
                            : null,
                        child: _webImage != null
                            ? ClipOval(
                                child: Image.memory(_webImage!,
                                    width: 140,
                                    height: 140,
                                    fit: BoxFit.cover))
                            : (widget.user.selfiePath == null
                                ? Icon(Icons.person,
                                    size: 70, color: cs.primary)
                                : null),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: cs.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.user.name,
                  style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
                Text(
                  widget.user.role == 'volunteer'
                      ? l10n.volunteer
                      : l10n.individual,
                  style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: cs.onSurface.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 30),

                // ── Phone ────────────────────────────────────────────
                _settingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(Icons.phone, l10n.phoneNumber),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 11,
                        decoration: InputDecoration(
                          hintText: '01xxxxxxxxx',
                          hintStyle: GoogleFonts.cairo(
                              color:
                                  cs.onSurface.withValues(alpha: 0.4)),
                          prefixIcon: Icon(Icons.phone_android,
                              color: cs.primary),
                          counterText: '',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Password ─────────────────────────────────────────
                _settingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(Icons.lock, l10n.changePassword),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        decoration: InputDecoration(
                          hintText: l10n.newPassword,
                          hintStyle: GoogleFonts.cairo(
                              color:
                                  cs.onSurface.withValues(alpha: 0.4)),
                          prefixIcon: Icon(Icons.lock_outline,
                              color: cs.primary),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color:
                                  cs.onSurface.withValues(alpha: 0.5),
                            ),
                            onPressed: () => setState(() =>
                                _isPasswordVisible =
                                    !_isPasswordVisible),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _confirmPasswordController,
                        obscureText: !_isConfirmPasswordVisible,
                        decoration: InputDecoration(
                          hintText: l10n.confirmPassword,
                          hintStyle: GoogleFonts.cairo(
                              color:
                                  cs.onSurface.withValues(alpha: 0.4)),
                          prefixIcon: Icon(Icons.lock_outline,
                              color: cs.primary),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isConfirmPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color:
                                  cs.onSurface.withValues(alpha: 0.5),
                            ),
                            onPressed: () => setState(() =>
                                _isConfirmPasswordVisible =
                                    !_isConfirmPasswordVisible),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Dark Mode ────────────────────────────────────────
                _buildDarkModeSection(),
                const SizedBox(height: 20),

                // ── Language ─────────────────────────────────────────
                _buildLanguageSection(),
                const SizedBox(height: 30),

                // ── Save Button ──────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _onSave,
                    child: isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white)
                        : Text(
                            l10n.saveChanges,
                            style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Delete Account Button ────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red, width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: isLoading ? null : _onDeleteAccount,
                    child: Text(
                      l10n.deleteAccountButton,
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // ── Logout Button ────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.primary,
                      side: BorderSide(color: cs.primary, width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: isLoading ? null : _onLogout,
                    child: Text(
                      l10n.logout,
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
