import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/services/tts_service.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/widgets/accessible_text_field.dart';

class CreateRequestDialog extends StatefulWidget {
  final void Function(String requestType, String description, String location) onSubmit;

  const CreateRequestDialog({super.key, required this.onSubmit});

  @override
  State<CreateRequestDialog> createState() => _CreateRequestDialogState();
}

class _CreateRequestDialogState extends State<CreateRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _requestTypeController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    TtsService().speak('نافذة إنشاء طلب مساعدة جديد. أدخل نوع الطلب والموقع والتفاصيل.');
  }

  @override
  void dispose() {
    _requestTypeController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.add_circle, color: cs.primary, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      l10n.newHelpRequestTitle,
                      style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: cs.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AccessibleTextField(
                  controller: _requestTypeController,
                  label: l10n.requestType,
                  prefixIcon: Icons.help_outline,
                  validator: (v) => v == null || v.isEmpty ? l10n.errorRequired : null,
                ),
                const SizedBox(height: 16),
                AccessibleTextField(
                  controller: _locationController,
                  label: l10n.location,
                  prefixIcon: Icons.location_on,
                  validator: (v) => v == null || v.isEmpty ? l10n.errorRequired : null,
                ),
                const SizedBox(height: 16),
                AccessibleTextField(
                  controller: _descriptionController,
                  label: l10n.requestDetailsLabel,
                  prefixIcon: Icons.description,
                  maxLines: 4,
                  validator: (v) => v == null || v.isEmpty ? l10n.errorRequired : null,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: cs.outline.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          TtsService().speak('تم الإلغاء');
                          Navigator.pop(context);
                        },
                        child: Text(
                          l10n.cancel,
                          style: GoogleFonts.cairo(fontSize: 16, color: cs.onSurface.withValues(alpha: 0.7)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            Navigator.pop(context);
                            widget.onSubmit(
                              _requestTypeController.text,
                              _descriptionController.text,
                              _locationController.text,
                            );
                          }
                        },
                        child: Text(
                          l10n.sendRequestButton,
                          style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
