import 'package:flutter/material.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/services/api_service.dart';

class RatingDialog extends StatefulWidget {
  final int requestId;
  final int volunteerId;
  final String volunteerName;

  const RatingDialog({
    super.key,
    required this.requestId,
    required this.volunteerId,
    required this.volunteerName,
  });

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int selectedRating = 0;
  final TextEditingController commentController = TextEditingController();
  bool isSubmitting = false;

  Future<void> submitRating() async {
    if (selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.selectRatingError, style: GoogleFonts.cairo()),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      var uri = Uri.parse(ApiConstants.createRatingUrl);
      var request = http.MultipartRequest("POST", uri);
      request.fields['request_id'] = widget.requestId.toString();
      request.fields['volunteer_id'] = widget.volunteerId.toString();
      request.fields['rating'] = selectedRating.toString();
      request.fields['comment'] = commentController.text;

      // Use the project-wide ApiClient singleton so the Authorization: Bearer
      // token is automatically injected from secure storage — same pattern used
      // in volunteer_stats_card.dart and all other authenticated callers.
      var response = await locator<ApiClient>().send(request);

      if (!mounted) return;

      if (response.statusCode == 200) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.thanksForRating, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.ratingFailed, style: GoogleFonts.cairo()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorConnection, style: GoogleFonts.cairo()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.star, size: 50, color: Colors.amber),
              ),
              const SizedBox(height: 20),
              
              Text(
                AppLocalizations.of(context)!.rateVolunteer,
                style: GoogleFonts.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal[800],
                ),
              ),
              const SizedBox(height: 8),
              
              Text(
                widget.volunteerName,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              
              // Star Rating — wrapped in FittedBox to prevent RenderFlex overflow
              // on narrow screens (was overflowing by ~33 px at size 45).
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: isSubmitting ? null : () {
                        setState(() => selectedRating = index + 1);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          index < selectedRating ? Icons.star : Icons.star_border,
                          size: 45,
                          color: index < selectedRating ? Colors.amber : Colors.grey[400],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 24),
              
              // Comment Field
              TextField(
                controller: commentController,
                maxLines: 3,
                enabled: !isSubmitting,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.commentLabel,
                  labelStyle: GoogleFonts.cairo(),
                  hintText: AppLocalizations.of(context)!.commentHint,
                  hintStyle: GoogleFonts.cairo(color: Colors.grey[400]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.teal, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: Colors.grey[400]!),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isSubmitting ? null : () => Navigator.pop(context),
                      child: Text(
                        "إلغاء",
                        style: GoogleFonts.cairo(fontSize: 16, color: Colors.grey[700]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isSubmitting ? null : submitRating,
                      child: isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              "إرسال",
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }
}