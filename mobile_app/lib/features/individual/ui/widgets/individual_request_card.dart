import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_cubit.dart';
import 'package:mobile_app/features/chat/ui/screens/chat_screen.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/public_profile_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:url_launcher/url_launcher.dart';

class IndividualRequestCard extends StatelessWidget {
  final HelpRequestModel request;
  final UserModel currentUser;
  final void Function(int requestId, String status) onCancel;
  final void Function(int requestId, String action) onRespondToVolunteer;
  final void Function(int requestId, int volunteerId, String volunteerName) onComplete;

  const IndividualRequestCard({
    super.key,
    required this.request,
    required this.currentUser,
    required this.onCancel,
    required this.onRespondToVolunteer,
    required this.onComplete,
  });

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      return "${dt.day}/${dt.month}/${dt.year} - ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return isoDate;
    }
  }

  Future<void> _makePhoneCall(String phoneNumber, BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorCallFailed, style: GoogleFonts.cairo())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    MaterialColor statusColor = request.status == "pending"
        ? Colors.orange
        : request.status == "accepted"
            ? Colors.blue
            : request.status == "confirmed"
                ? Colors.green
                : Colors.grey;

    String statusText = request.status == "pending"
        ? l10n.statusPending
        : request.status == "accepted"
            ? l10n.statusAccepted
            : request.status == "confirmed"
                ? l10n.statusConfirmed
                : request.status;

    bool isActive = request.status == "pending" || request.status == "accepted";

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: isActive ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isActive
            ? BorderSide(color: statusColor.withValues(alpha: 0.6), width: 2)
            : BorderSide(color: Colors.grey.withValues(alpha: 0.2), width: 1),
      ),
      shadowColor: isActive ? statusColor.withValues(alpha: 0.4) : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor[800]),
                  ),
                ),
                Text(
                  _formatDate(request.createdAt),
                  style: GoogleFonts.cairo(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.5)),
                ),
              ],
            ),
            const Divider(height: 20, thickness: 1),
            Row(
              children: [
                Icon(Icons.help_outline, size: 20, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request.requestType,
                    style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: cs.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on, size: 18, color: cs.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request.location,
                    style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.6)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              request.description,
              style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.8), height: 1.5),
            ),
            if (request.status == "pending" || request.status == "accepted") ...[
              const Divider(height: 24, thickness: 1),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => onCancel(request.id, request.status),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(l10n.cancelRequestButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
            if (request.volunteer != null) ...[
              const Divider(height: 24, thickness: 1),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.volunteerLabel,
                      style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue[800]),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => BlocProvider(
                            create: (_) => PublicProfileCubit(
                              repository: locator<ProfileRepository>(),
                              userId: request.volunteer!.id,
                            ),
                            child: PublicProfileScreen(
                              userId: request.volunteer!.id,
                              currentUserRole: currentUser.role,
                            ),
                          ),
                        ));
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.blue.withValues(alpha: 0.1),
                            backgroundImage: request.volunteer!.selfiePath != null
                                ? NetworkImage(ApiConstants.getUploadedFileUrl(request.volunteer!.selfiePath!))
                                : null,
                            child: request.volunteer!.selfiePath == null
                                ? const Icon(Icons.person, size: 25, color: Colors.blue)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.volunteer!.name,
                                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue[900]),
                                ),
                                Text(
                                  request.volunteer!.phone,
                                  style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.6)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (request.status == "accepted") ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _makePhoneCall(request.volunteer!.phone, context),
                              icon: const Icon(Icons.phone, size: 18),
                              label: Text(l10n.callButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => onRespondToVolunteer(request.id, "accept"),
                              icon: const Icon(Icons.check, size: 18),
                              label: Text(l10n.acceptButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => onRespondToVolunteer(request.id, "reject"),
                              icon: const Icon(Icons.close, size: 18),
                              label: Text(l10n.rejectButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (request.status == "confirmed") ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => BlocProvider(
                                    create: (_) => ChatCubit(
                                      repository: locator<ChatRepository>(),
                                      requestId: request.id,
                                      currentUserId: currentUser.id,
                                      otherUserId: request.volunteer!.toUserModel().id,
                                    ),
                                    child: ChatScreen(
                                      requestId: request.id,
                                      currentUser: currentUser,
                                      otherUser: request.volunteer!.toUserModel(),
                                    ),
                                  ),
                                ));
                              },
                              icon: const Icon(Icons.chat, size: 18),
                              label: Text(l10n.chatButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _makePhoneCall(request.volunteer!.phone, context),
                              icon: const Icon(Icons.phone, size: 18),
                              label: Text(l10n.callButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purple,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => onComplete(request.id, request.volunteer!.id, request.volunteer!.name),
                              icon: const Icon(Icons.check_circle, size: 18),
                              label: Text(l10n.completeButton, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
