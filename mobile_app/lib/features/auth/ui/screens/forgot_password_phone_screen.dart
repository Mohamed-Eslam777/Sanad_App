import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_state.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_otp_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Step 1 of forgot-password flow — enter phone number.
///
/// Delegates OTP sending to [ForgotPasswordCubit].
class ForgotPasswordPhoneScreen extends StatefulWidget {
  const ForgotPasswordPhoneScreen({super.key});

  @override
  State<ForgotPasswordPhoneScreen> createState() =>
      _ForgotPasswordPhoneScreenState();
}

class _ForgotPasswordPhoneScreenState
    extends State<ForgotPasswordPhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  String phone = '';

  void _onSendOtp() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    context.read<ForgotPasswordCubit>().sendOtp(phone: phone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listener: (context, state) {
        switch (state.status) {
          case ForgotPasswordStatus.otpSent:
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.green,
              content: Text(
                state.successMessage ?? l10n.sentSuccess,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ));
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<ForgotPasswordCubit>(),
                  child: ForgotPasswordOtpScreen(phone: phone),
                ),
              ),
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
            title: Text(l10n.forgotPasswordTitle,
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
                    Icon(Icons.phone_android,
                        size: 80, color: cs.primary),
                    const SizedBox(height: 20),
                    Text(l10n.enterPhoneNumber,
                        style: GoogleFonts.cairo(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: cs.primary)),
                    const SizedBox(height: 10),
                    Text(l10n.verificationCodeSent,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            color: cs.onSurface
                                .withValues(alpha: 0.6))),
                    const SizedBox(height: 30),
                    TextFormField(
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.phoneLabel,
                        labelStyle: GoogleFonts.cairo(),
                        prefixIcon:
                            Icon(Icons.phone, color: cs.primary),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return l10n.errorRequired;
                        }
                        if (!RegExp(r'^01[0-2,5]{1}[0-9]{8}$')
                            .hasMatch(v)) {
                          return l10n.errorPhoneInvalid;
                        }
                        return null;
                      },
                      onSaved: (v) => phone = v!,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _onSendOtp,
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(l10n.sendCodeButton,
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
