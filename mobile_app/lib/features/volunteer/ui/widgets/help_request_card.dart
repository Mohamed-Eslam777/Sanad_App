import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/config/app_config.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_cubit.dart';
import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/ui/screens/chat_screen.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/public_profile_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpRequestCard extends StatelessWidget {
  final HelpRequestModel request;
  final UserModel currentUser;
  final double? distanceKm;
  final String? eta;
  final ValueChanged<int> onAccept;

  const HelpRequestCard({
    super.key,
    required this.request,
    required this.currentUser,
    this.distanceKm,
    this.eta,
    required this.onAccept,
  });

  /// Opens Google Maps static image for mini-map preview
  String _getStaticMapUrl(double lat, double lng) {
    final apiKey = AppConfig.googleMapsApiKey;
    return 'https://maps.googleapis.com/maps/api/staticmap'
        '?center=$lat,$lng&zoom=15&size=600x200&maptype=roadmap'
        '&markers=color:red%7C$lat,$lng&key=$apiKey';
  }

  /// Opens Google Maps navigation
  Future<void> _openNavigation(double lat, double lng, BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Could not open navigation.", style: GoogleFonts.cairo()),
        ),
      );
    }
  }

  /// Opens map at location
  Future<void> _openInMaps(double lat, double lng, BuildContext context) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Could not open maps.", style: GoogleFonts.cairo()),
        ),
      );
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
    final individual = request.individual;
    if (individual == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Individual Profile Section
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => BlocProvider(
                        create: (_) => PublicProfileCubit(
                          repository: locator<ProfileRepository>(),
                          userId: individual.id,
                        ),
                        child: PublicProfileScreen(
                          userId: individual.id,
                          currentUserRole: currentUser.role,
                        ),
                      ),
                    ));
                  },
                  child: CircleAvatar(
                    radius: 35,
                    backgroundColor: cs.primary.withValues(alpha: 0.1),
                    backgroundImage: individual.selfiePath != null
                        ? NetworkImage(ApiConstants.getUploadedFileUrl(individual.selfiePath!))
                        : null,
                    child: individual.selfiePath == null
                        ? Icon(Icons.person, size: 35, color: cs.primary)
                        : null,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        individual.name,
                        style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: cs.primary),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 16, color: cs.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              request.location,
                              style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.6)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (individual.disabilityType != null && individual.disabilityType!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              individual.disabilityType!,
                              style: GoogleFonts.cairo(fontSize: 12, color: Colors.orange[800]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // Distance & ETA row
            if (distanceKm != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.directions_walk, color: cs.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${distanceKm!.toStringAsFixed(1)} كم',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: cs.primary, fontSize: 14),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.access_time, color: Colors.orange, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      'الوصول: $eta',
                      style: GoogleFonts.cairo(fontSize: 13, color: Colors.orange[800], fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],

            // Mini-map preview
            if (request.hasCoordinates) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => _openInMaps(request.latitude!, request.longitude!, context),
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Image.network(
                        _getStaticMapUrl(request.latitude!, request.longitude!),
                        width: double.infinity,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: cs.primary.withValues(alpha: 0.05),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.map, color: cs.primary, size: 32),
                                Text('عرض الموقع', style: GoogleFonts.cairo(color: cs.primary, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 6, right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.open_in_new, color: Colors.white, size: 12),
                              const SizedBox(width: 4),
                              Text('فتح الخريطة', style: GoogleFonts.cairo(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const Divider(height: 24, thickness: 1),

            Row(
              children: [
                Icon(Icons.help_outline, size: 20, color: cs.primary),
                const SizedBox(width: 8),
                Text("نوع المساعدة:", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: cs.onSurface.withValues(alpha: 0.6))),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(request.requestType, style: GoogleFonts.cairo(fontSize: 14, color: cs.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text("التفاصيل:", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 6),
            Text(request.description, style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.8), height: 1.5)),

            const SizedBox(height: 16),

            if (request.status == "pending") ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _makePhoneCall(individual.phone, context),
                      icon: const Icon(Icons.phone, size: 20),
                      label: Text("اتصال", style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => onAccept(request.id),
                      icon: const Icon(Icons.check_circle, size: 20),
                      label: Text("قبول الطلب", style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              if (request.hasCoordinates) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _openNavigation(request.latitude!, request.longitude!, context),
                    icon: const Icon(Icons.navigation, size: 18),
                    label: Text("التنقل إلى الموقع", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ] else if (request.status == "accepted") ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.hourglass_empty, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.waitingForApproval,
                        style: GoogleFonts.cairo(fontSize: 14, color: Colors.orange[900], fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (request.status == "confirmed") ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => BlocProvider(
                            create: (_) => ChatCubit(
                              repository: locator<ChatRepository>(),
                              requestId: request.id,
                              currentUserId: currentUser.id,
                              otherUserId: individual.toUserModel().id,
                            ),
                            child: ChatScreen(requestId: request.id, currentUser: currentUser, otherUser: individual.toUserModel()),
                          ),
                        ));
                      },
                      icon: const Icon(Icons.chat, size: 20),
                      label: Text(l10n.chatButton, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _makePhoneCall(individual.phone, context),
                      icon: const Icon(Icons.phone, size: 20),
                      label: Text(l10n.callButton, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              if (request.hasCoordinates) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _openNavigation(request.latitude!, request.longitude!, context),
                    icon: const Icon(Icons.navigation, size: 18),
                    label: Text("التنقل إلى الموقع", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
