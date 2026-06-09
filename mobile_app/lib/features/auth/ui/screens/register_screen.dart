import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/core/services/tts_service.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/core/utils/voice_flow_mixin.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_state.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/widgets/voice_toggle_button.dart';
import 'package:mobile_app/shared/widgets/wave_loader.dart';

/// Registration screen — multi-page wizard for new user sign-up.
///
/// Delegates the HTTP registration call to [RegisterCubit] while
/// retaining ephemeral UI state (form controllers, page navigation,
/// voice flow via [VoiceFlowMixin]).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with VoiceFlowMixin {
  @override
  String get pageTitle => 'شاشة إنشاء حساب جديد';
  @override
  String get pageInstructions =>
      'يرجى ملء البيانات المطلوبة مثل الاسم والعمر والهاتف والبريد';

  final _pageController = PageController();
  final _formKey1 = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();
  final _formKey3 = GlobalKey<FormState>();
  int _currentPage = 0;

  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _customDisCtrl = TextEditingController();

  String _gender = 'male';
  String _role = 'needy';
  String? _selectedDisability;
  XFile? _idCardImage;
  XFile? _selfieImage;
  final _picker = ImagePicker();

  final _disabilityKeys = [
    'physical', 'visual', 'hearing', 'mental', 'learning', 'other',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _customDisCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _startVoiceRegistration() {
    runVoiceForm([
      VoiceQuestion(question: 'ما هو اسمك الكامل؟', controller: _nameCtrl),
      VoiceQuestion(question: 'كم عمرك؟', controller: _ageCtrl),
      VoiceQuestion(question: 'ما هو رقم هاتفك؟', controller: _phoneCtrl),
      VoiceQuestion(
          question: 'ما هو بريدك الإلكتروني؟', controller: _emailCtrl),
    ]);
  }

  void _nextPage() {
    if (_currentPage == 0 && !(_formKey1.currentState?.validate() ?? false)) {
      return;
    }
    if (_currentPage == 1 && !(_formKey2.currentState?.validate() ?? false)) {
      return;
    }
    if (_currentPage == 2 && !(_formKey3.currentState?.validate() ?? false)) {
      return;
    }
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _onRegister();
    }
  }

  void _onRegister() {
    final genderValue = _gender == 'male' ? 'ذكر' : 'أنثى';
    final disabilityValue = RegisterCubit.resolveDisabilityValue(
      _role == 'needy' ? _selectedDisability : null,
      _customDisCtrl.text.trim(),
    );

    context.read<RegisterCubit>().register(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          role: _role,
          phone: _phoneCtrl.text.trim(),
          age: _ageCtrl.text.trim(),
          gender: genderValue,
          disabilityType: disabilityValue,
          idCardImage: _idCardImage,
          selfieImage: _selfieImage,
        );
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const WaveLoader(),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context)!.creatingAccount,
              style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
                decoration: TextDecoration.none,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // -- State machine banner --------------------------------------------------

  _StateConfig _stateConfig(VoiceState s) {
    switch (s) {
      case VoiceState.speakingQuestion:
        return const _StateConfig(Colors.blue, Icons.volume_up, 'جاري طرح السؤال...');
      case VoiceState.speakingCountdown:
        return const _StateConfig(Colors.orange, Icons.timer, 'جاري العد التنازلي...');
      case VoiceState.listening:
        return const _StateConfig(Colors.green, Icons.mic, 'أتحدث الآن');
      case VoiceState.confirming:
        return const _StateConfig(
            Colors.purple, Icons.help_outline, 'هل هذا صحيح أم لا...');
      case VoiceState.done:
        return const _StateConfig(
            Colors.teal, Icons.check_circle, 'اكتمل التسجيل');
      case VoiceState.idle:
        return const _StateConfig(
            Colors.transparent, Icons.mic_none, '');
    }
  }

  Widget _buildVoiceStateBanner() {
    if (voiceState == VoiceState.idle) return const SizedBox.shrink();
    final cfg = _stateConfig(voiceState);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: cfg.color.withValues(alpha: 0.15),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(cfg.icon, color: cfg.color, size: 20),
        const SizedBox(width: 8),
        Text(cfg.label,
            style: GoogleFonts.cairo(
                fontSize: 14, fontWeight: FontWeight.bold, color: cfg.color)),
        if (currentQuestion.isNotEmpty) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text('— $currentQuestion',
                style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: cfg.color.withValues(alpha: 0.8)),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ]),
    );
  }

  // -- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        switch (state.status) {
          case RegisterStatus.loading:
            _showLoadingDialog();

          case RegisterStatus.success:
            Navigator.pop(context); // close loading
            TtsService().speak('تم إنشاء حسابك بنجاح. يمكنك الآن تسجيل الدخول.');
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.green,
              content: Text(l10n.successRegister),
            ));
            context.read<RegisterCubit>().resetStatus();
            context.go('/login'); // navigate to login via GoRouter

          case RegisterStatus.failure:
            // Dismiss loading if it was showing
            if (Navigator.canPop(context)) Navigator.pop(context);
            final msg = switch (state.errorMessage) {
              'invalid_phone' => l10n.errorPhoneInvalid,
              'media_required' => l10n.errorMediaRequired,
              'connection_error' => l10n.errorServerDown,
              _ => l10n.errorRegisterFailed,
            };
            TtsService().speak('حدث خطأ. يرجى المحاولة مرة أخرى.');
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: Colors.red,
              content: Text(msg),
            ));
            context.read<RegisterCubit>().resetStatus();

          case RegisterStatus.initial:
            break;
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Colors.white,
          floatingActionButton:
              const VoiceKillSwitchFAB(heroTag: 'voice_fab'),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.startFloat,
          appBar: AppBar(
            title: Text(l10n.registerTitle,
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
            backgroundColor: Colors.teal,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              const VoiceToggleButton(),
              IconButton(
                tooltip: isVoiceFlowRunning
                    ? 'إيقاف التسجيل الصوتي'
                    : 'بدء التسجيل الصوتي',
                icon: Icon(
                  isVoiceFlowRunning ? Icons.mic_off : Icons.mic,
                  color:
                      isVoiceFlowRunning ? Colors.red[200] : Colors.white,
                ),
                onPressed: _startVoiceRegistration,
              ),
            ],
          ),
          body: Column(
            children: [
              LinearProgressIndicator(
                value: (_currentPage + 1) / 4,
                backgroundColor: Colors.teal.withValues(alpha: 0.2),
                color: Colors.teal,
                minHeight: 6,
              ),
              _buildVoiceStateBanner(),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  children: [
                    _buildPage1(l10n, cs),
                    _buildPage2(l10n, cs),
                    _buildPage3(l10n, cs),
                    _buildPage4(l10n, cs),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(children: [
                  if (_currentPage > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding:
                              const EdgeInsets.symmetric(vertical: 15),
                          foregroundColor: Colors.teal,
                          side: const BorderSide(color: Colors.teal),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        ),
                        child: Text(l10n.back,
                            style: GoogleFonts.cairo(
                                fontSize: 17,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 15),
                  ],
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 15),
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _nextPage,
                      child: Text(
                        _currentPage == 3
                            ? l10n.createAccount
                            : l10n.next,
                        style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }

  // -- Pages -----------------------------------------------------------------

  Widget _buildPage1(AppLocalizations l10n, ColorScheme cs) {
    return _pageWrapper(
      formKey: _formKey1,
      title: l10n.personalData,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple.shade400, Colors.deepPurple.shade700],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Icon(
              voiceState == VoiceState.listening ? Icons.mic : Icons.mic_none,
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(height: 8),
            const Text('التسجيل الصوتي',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontFamily: 'Arial')),
            const SizedBox(height: 4),
            const Text('يمكنك ملء البيانات بالتحدث بصوتك',
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    fontFamily: 'Arial'),
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.deepPurple,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              onPressed:
                  isVoiceFlowRunning ? stopVoiceFlow : _startVoiceRegistration,
              icon: Icon(isVoiceFlowRunning ? Icons.stop : Icons.play_arrow),
              label: Text(isVoiceFlowRunning ? 'إيقاف' : 'ابدأ الآن',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontFamily: 'Arial')),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        _field(
          controller: _nameCtrl,
          label: l10n.fullName,
          icon: Icons.person,
          validator: (v) => (v?.isEmpty ?? true) ? l10n.errorRequired : null,
        ),
        Row(children: [
          Expanded(
            child: _field(
              controller: _ageCtrl,
              label: l10n.age,
              icon: Icons.cake,
              keyboardType: TextInputType.number,
              validator: (v) =>
                  (v?.isEmpty ?? true) ? l10n.errorRequired : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: _genderDropdown(l10n)),
        ]),
        _field(
          controller: _phoneCtrl,
          label: l10n.phone,
          icon: Icons.phone,
          keyboardType: TextInputType.phone,
          validator: (v) => (v?.isEmpty ?? true) ? l10n.errorRequired : null,
        ),
      ],
    );
  }

  Widget _buildPage2(AppLocalizations l10n, ColorScheme cs) {
    return _pageWrapper(
      formKey: _formKey2,
      title: l10n.loginData,
      children: [
        _field(
          controller: _emailCtrl,
          label: l10n.emailLabel,
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v?.isEmpty ?? true) return l10n.errorRequired;
            if (!v!.contains('@')) return l10n.errorInvalidEmail;
            return null;
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _field(
              controller: _passwordCtrl,
              label: l10n.passwordLabel,
              icon: Icons.lock,
              obscureText: true,
              validator: (v) =>
                  (v?.length ?? 0) < 6 ? l10n.errorPasswordShort : null,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Min 8 chars, uppercase, lowercase, number & special character',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        _field(
          controller: _confirmCtrl,
          label: l10n.confirmPassword,
          icon: Icons.lock_clock,
          obscureText: true,
          validator: (v) =>
              v != _passwordCtrl.text ? l10n.errorPasswordMismatch : null,
        ),
      ],
    );
  }

  Widget _buildPage3(AppLocalizations l10n, ColorScheme cs) {
    return _pageWrapper(
      formKey: _formKey3,
      title: l10n.accountType,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _role,
          decoration: InputDecoration(
            prefixIcon:
                const Icon(Icons.assignment_ind, color: Colors.teal),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: [
            DropdownMenuItem(
                value: 'needy',
                child: Text(l10n.searchForHelp,
                    style: GoogleFonts.cairo())),
            DropdownMenuItem(
                value: 'volunteer',
                child:
                    Text(l10n.volunteer, style: GoogleFonts.cairo())),
          ],
          onChanged: (v) => setState(() {
            _role = v!;
            if (_role == 'volunteer') _selectedDisability = null;
          }),
        ),
        if (_role == 'needy') ...[
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _selectedDisability,
            decoration: InputDecoration(
              labelText: l10n.disabilityType,
              prefixIcon:
                  const Icon(Icons.accessible, color: Colors.teal),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            items: _disabilityKeys.map((k) {
              final labels = {
                'physical': l10n.disabilityPhysical,
                'visual': l10n.disabilityVisual,
                'hearing': l10n.disabilityHearing,
                'mental': l10n.disabilityMental,
                'learning': l10n.disabilityLearning,
                'other': l10n.other,
              };
              return DropdownMenuItem(
                  value: k,
                  child: Text(labels[k]!, style: GoogleFonts.cairo()));
            }).toList(),
            onChanged: (v) => setState(() => _selectedDisability = v),
          ),
          if (_selectedDisability == 'other')
            _field(
              controller: _customDisCtrl,
              label: l10n.enterDisability,
              icon: Icons.edit,
            ),
        ],
      ],
    );
  }

  Widget _buildPage4(AppLocalizations l10n, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.requiredDocs,
                style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal)),
            const SizedBox(height: 30),
            Row(children: [
              Expanded(
                child: _imagePickerCard(
                  label: l10n.idCard,
                  icon: Icons.credit_card,
                  image: _idCardImage,
                  readyLabel: l10n.idCardReady,
                  onPick: () async {
                    final img = await _picker.pickImage(
                        source: ImageSource.gallery);
                    if (img != null) setState(() => _idCardImage = img);
                  },
                  onClear: () => setState(() => _idCardImage = null),
                  changeLabel: l10n.change,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _imagePickerCard(
                  label: l10n.selfie,
                  icon: Icons.camera_alt,
                  image: _selfieImage,
                  readyLabel: l10n.selfieReady,
                  onPick: () async {
                    final img = await _picker.pickImage(
                        source: ImageSource.gallery);
                    if (img != null) setState(() => _selfieImage = img);
                  },
                  onClear: () => setState(() => _selfieImage = null),
                  changeLabel: l10n.change,
                ),
              ),
            ]),
          ]),
    );
  }

  // -- Helpers ---------------------------------------------------------------

  Widget _pageWrapper({
    required GlobalKey<FormState> formKey,
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.cairo(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal)),
              const SizedBox(height: 20),
              ...children.map((w) =>
                  Padding(padding: const EdgeInsets.only(bottom: 16), child: w)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.cairo(),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(),
        prefixIcon: Icon(icon, color: Colors.teal),
        suffixIcon: obscureText
            ? null
            : IconButton(
                icon: const Icon(Icons.mic,
                    color: Colors.deepPurple, size: 20),
                tooltip: 'إدخال صوتي',
                onPressed: () async {
                  await TtsService().speak('يرجى قول قيمة حقل $label');
                  await Future.delayed(const Duration(milliseconds: 800));
                  final text =
                      await SanadAssistantService().recordAndTranscribe();
                  if (text != null && text.trim().isNotEmpty) {
                    controller.text = text.trim();
                    TtsService().speak('تم إدخال: ${text.trim()}');
                  }
                },
              ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.teal, width: 2),
        ),
      ),
    );
  }

  Widget _genderDropdown(AppLocalizations l10n) {
    return DropdownButtonFormField<String>(
      initialValue: _gender,
      decoration: InputDecoration(
        labelText: l10n.gender,
        labelStyle: GoogleFonts.cairo(),
        prefixIcon: const Icon(Icons.wc, color: Colors.teal),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: [
        DropdownMenuItem(
            value: 'male',
            child: Text(l10n.male, style: GoogleFonts.cairo())),
        DropdownMenuItem(
            value: 'female',
            child: Text(l10n.female, style: GoogleFonts.cairo())),
      ],
      onChanged: (v) => setState(() => _gender = v!),
    );
  }

  Widget _imagePickerCard({
    required String label,
    required IconData icon,
    required XFile? image,
    required String readyLabel,
    required VoidCallback onPick,
    required VoidCallback onClear,
    required String changeLabel,
  }) {
    return image == null
        ? ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueGrey,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onPick,
            icon: Icon(icon),
            label: Text(label, style: GoogleFonts.cairo()),
          )
        : Column(children: [
            Text(readyLabel,
                style: GoogleFonts.cairo(
                    color: Colors.teal, fontWeight: FontWeight.bold)),
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.delete, color: Colors.red, size: 18),
              label: Text(changeLabel,
                  style: GoogleFonts.cairo(color: Colors.red)),
            ),
          ]);
  }
}

class _StateConfig {
  final Color color;
  final IconData icon;
  final String label;
  const _StateConfig(this.color, this.icon, this.label);
}
