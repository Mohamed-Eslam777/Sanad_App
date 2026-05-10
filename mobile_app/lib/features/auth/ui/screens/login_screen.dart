import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/providers/voice_provider.dart';
import 'package:mobile_app/core/services/tts_service.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_state.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_phone_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/register_screen.dart';
import 'package:mobile_app/features/common/screens/banned_screen.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_dashboard_screen.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/individual/ui/screens/individual_dashboard.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_cubit.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_dashboard.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_cubit.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/widgets/voice_toggle_button.dart';
import 'package:mobile_app/shared/widgets/wave_loader.dart';

/// Login screen — delegates all network/auth logic to [LoginCubit].
///
/// Only manages ephemeral UI state (text controllers, password visibility).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isPasswordHidden = true;
  String email = '';
  String password = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 1. Request microphone permission for STT
      await Permission.microphone.request();

      // 2. Auto-announce screen if voice is enabled
      if (!mounted) return;
      final voiceEnabled = context.read<VoiceProvider>().isEnabled;
      if (voiceEnabled) {
        await TtsService().speak(
          'مرحبًا بك في شاشة سند. شاشة تسجيل الدخول. '
          'يرجى إدخال البريد الإلكتروني وكلمة المرور للمتابعة.',
        );
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _onLogin() {
    if (!_formKey.currentState!.validate()) return;
    context.read<LoginCubit>().login(email: email, password: password);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        switch (state.status) {
          case LoginStatus.loading:
            // Show loading dialog
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => Center(
                child: Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const WaveLoader(),
                    const SizedBox(height: 25),
                    Text(
                      l10n.loggingIn,
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: cs.primary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ]),
                ),
              ),
            );

          case LoginStatus.success:
            Navigator.pop(context); // close loading
            final user = state.user!;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.green,
              content: Text(
                l10n.welcomeUser(user.name),
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ));
            if (user.role == 'admin') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) => AdminDashboardCubit(
                      repository: locator<AdminRepository>(),
                    ),
                    child: const AdminDashboardScreen(),
                  ),
                ),
              );
            } else if (user.role == 'volunteer') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) => VolunteerDashboardCubit(
                      repository: locator<VolunteerRepository>(),
                      wsService: WebSocketService(),
                      currentUser: user,
                    ),
                    child: VolunteerDashboard(user: user),
                  ),
                ),
              );
            } else if (user.role == 'needy') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) => IndividualDashboardCubit(
                      repository: locator<IndividualRepository>(),
                      wsService: WebSocketService(),
                      currentUser: user,
                    ),
                    child: IndividualDashboard(user: user),
                  ),
                ),
              );
            }
            context.read<LoginCubit>().resetStatus();

          case LoginStatus.failure:
            Navigator.pop(context); // close loading
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.red,
              content: Text(
                state.errorMessage == 'connection_error'
                    ? l10n.errorServerDown
                    : l10n.errorLoginFailed,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ));
            context.read<LoginCubit>().resetStatus();

          case LoginStatus.banned:
            Navigator.pop(context); // close loading
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const BannedScreen()),
            );
            context.read<LoginCubit>().resetStatus();

          case LoginStatus.initial:
            break;
        }
      },
      builder: (context, state) {
        return Scaffold(
          floatingActionButton:
              const VoiceKillSwitchFAB(heroTag: 'voice_fab_login'),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.startFloat,
          appBar: AppBar(
            centerTitle: true,
            title: Text(l10n.login,
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold, color: Colors.white)),
            actions: const [VoiceToggleButton()],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.lock_person,
                          size: 80, color: cs.primary),
                    ),
                    const SizedBox(height: 30),

                    Text(l10n.welcomeBack,
                        style: GoogleFonts.cairo(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: cs.primary)),
                    const SizedBox(height: 10),
                    Text(l10n.loginToContinue,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            color:
                                cs.onSurface.withValues(alpha: 0.6))),
                    const SizedBox(height: 40),

                    // Email
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.cairo(),
                      onChanged: (v) => email = v,
                      validator: (v) {
                        if (v == null || v.isEmpty) return l10n.errorRequired;
                        if (!v.contains('@')) return l10n.errorInvalidEmail;
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        labelStyle: GoogleFonts.cairo(),
                        prefixIcon: Icon(Icons.email, color: cs.primary),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Password
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _isPasswordHidden,
                      style: GoogleFonts.cairo(),
                      onChanged: (v) => password = v,
                      validator: (v) => (v == null || v.isEmpty)
                          ? l10n.errorRequired
                          : null,
                      decoration: InputDecoration(
                        labelText: l10n.passwordLabel,
                        labelStyle: GoogleFonts.cairo(),
                        prefixIcon: Icon(Icons.lock, color: cs.primary),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordHidden
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color:
                                cs.onSurface.withValues(alpha: 0.5),
                          ),
                          onPressed: () => setState(
                              () => _isPasswordHidden = !_isPasswordHidden),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Login button
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _onLogin,
                        child: Text(l10n.loginButton,
                            style: GoogleFonts.cairo(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Forgot password
                    TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => BlocProvider(
                                    create: (_) =>
                                        locator<ForgotPasswordCubit>(),
                                    child:
                                        const ForgotPasswordPhoneScreen(),
                                  ))),
                      child: Text(l10n.forgotPasswordLink,
                          style: GoogleFonts.cairo(
                              fontSize: 15,
                              color: cs.primary,
                              fontWeight: FontWeight.bold)),
                    ),

                    // Register link
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen())),
                      child: Text(l10n.noAccountLink,
                          style: GoogleFonts.cairo(
                              fontSize: 15,
                              color: cs.primary,
                              fontWeight: FontWeight.bold)),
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
