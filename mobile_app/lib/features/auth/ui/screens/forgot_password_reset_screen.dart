import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_state.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Step 3 of forgot-password flow — set new password.
///
/// Delegates password reset to the shared [ForgotPasswordCubit].
class ForgotPasswordResetScreen extends StatefulWidget {
  final String phone;
  final String otpCode;

  const ForgotPasswordResetScreen({
    super.key,
    required this.phone,
    required this.otpCode,
  });

  @override
  State<ForgotPasswordResetScreen> createState() =>
      _ForgotPasswordResetScreenState();
}

class _ForgotPasswordResetScreenState
    extends State<ForgotPasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  String newPassword = '';
  String confirmPassword = '';
  bool _isPasswordHidden = true;

  void _onResetPassword() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: Colors.red,
        content: Text(
          AppLocalizations.of(context)!.errorPasswordMismatch,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
      ));
      return;
    }

    context.read<ForgotPasswordCubit>().resetPassword(
          phone: widget.phone,
          otpCode: widget.otpCode,
          newPassword: newPassword,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listener: (context, state) {
        switch (state.status) {
          case ForgotPasswordStatus.passwordReset:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.green,
              content: Text(
                state.successMessage ?? l10n.successPasswordReset,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ));
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (Route<dynamic> route) => false,
            );

          case ForgotPasswordStatus.failure:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.red,
              content: Text(
                state.errorMessage == 'connection_error'
                    ? l10n.errorServerDown
                    : (state.errorMessage ?? l10n.error),
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ));
            context.read<ForgotPasswordCubit>().resetStatus();

          default:
            break;
        }
      },
      builder: (context, state) {
        final isLoading = state.status == ForgotPasswordStatus.loading;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.newPasswordTitle,
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_reset,
                        size: 80, color: cs.primary),
                    const SizedBox(height: 20),
                    Text(l10n.setNewPassword,
                        style: GoogleFonts.cairo(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: cs.primary)),
                    const SizedBox(height: 30),
                    TextFormField(
                      obscureText: _isPasswordHidden,
                      decoration: InputDecoration(
                        labelText: l10n.newPasswordLabel,
                        labelStyle: GoogleFonts.cairo(),
                        prefixIcon:
                            Icon(Icons.lock, color: cs.primary),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordHidden
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: cs.onSurface
                                .withValues(alpha: 0.5),
                          ),
                          onPressed: () => setState(() =>
                              _isPasswordHidden =
                                  !_isPasswordHidden),
                        ),
                      ),
                      validator: (v) => v == null || v.isEmpty
                          ? l10n.errorRequired
                          : (v.length < 6
                              ? l10n.errorPasswordShort
                              : null),
                      onSaved: (v) => newPassword = v!,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      obscureText: _isPasswordHidden,
                      decoration: InputDecoration(
                        labelText: l10n.confirmPasswordLabel,
                        labelStyle: GoogleFonts.cairo(),
                        prefixIcon: Icon(Icons.lock_outline,
                            color: cs.primary),
                      ),
                      validator: (v) => v == null || v.isEmpty
                          ? l10n.errorRequired
                          : null,
                      onSaved: (v) => confirmPassword = v!,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed:
                            isLoading ? null : _onResetPassword,
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(l10n.changeButton,
                                style: GoogleFonts.cairo(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
