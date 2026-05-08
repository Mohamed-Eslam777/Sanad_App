import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_state.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_reset_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Step 2 of forgot-password flow — enter the OTP code.
///
/// Delegates OTP verification to the shared [ForgotPasswordCubit].
class ForgotPasswordOtpScreen extends StatefulWidget {
  final String phone;

  const ForgotPasswordOtpScreen({super.key, required this.phone});

  @override
  State<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState
    extends State<ForgotPasswordOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  String otpCode = '';

  void _onVerifyOtp() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    context.read<ForgotPasswordCubit>().verifyOtp(
          phone: widget.phone,
          otpCode: otpCode,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listener: (context, state) {
        switch (state.status) {
          case ForgotPasswordStatus.otpVerified:
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<ForgotPasswordCubit>(),
                  child: ForgotPasswordResetScreen(
                    phone: widget.phone,
                    otpCode: otpCode,
                  ),
                ),
              ),
            );

          case ForgotPasswordStatus.failure:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.red,
              content: Text(
                state.errorMessage == 'connection_error'
                    ? l10n.errorServerDown
                    : (state.errorMessage ?? l10n.errorInvalidOtp),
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
            title: Text(l10n.verificationCodeTitle,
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
                    Icon(Icons.message, size: 80, color: cs.primary),
                    const SizedBox(height: 20),
                    Text(l10n.enterVerificationCode,
                        style: GoogleFonts.cairo(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: cs.primary)),
                    const SizedBox(height: 10),
                    Text(l10n.codeSentTo(widget.phone),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            color: cs.onSurface
                                .withValues(alpha: 0.6))),
                    const SizedBox(height: 30),
                    TextFormField(
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 24,
                          letterSpacing: 8.0,
                          fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: l10n.verificationCodeTitle,
                        labelStyle:
                            GoogleFonts.cairo(letterSpacing: 0),
                      ),
                      validator: (v) {
                        if (v == null ||
                            v.isEmpty ||
                            v.length != 6) {
                          return l10n.errorInvalidOtpLength;
                        }
                        return null;
                      },
                      onSaved: (v) => otpCode = v!,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _onVerifyOtp,
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(l10n.verifyButton,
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
