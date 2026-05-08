import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_cubit.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_user_details_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

class AdminUserListTile extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool isVolunteer;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;

  const AdminUserListTile({
    super.key,
    required this.user,
    required this.isVolunteer,
    required this.onDelete,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool isActive = user['is_active'] ?? true;
    final double? avgRating = isVolunteer && user['avg_rating'] != null
        ? double.tryParse(user['avg_rating'].toString())
        : null;
    final int ratingsCount = isVolunteer && user['ratings_count'] != null
        ? int.tryParse(user['ratings_count'].toString()) ?? 0
        : 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlocProvider(
                create: (_) => AdminUserDetailsCubit(
                  repository: locator<AdminRepository>(),
                  userId: user['id'],
                ),
                child: AdminUserDetailsScreen(
                  userId: user['id'],
                  userName: user['name'] ?? l10n.noName,
                ),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.blueGrey.withValues(alpha: 0.1),
                    backgroundImage: user['selfie_path'] != null
                        ? NetworkImage(ApiConstants.getUploadedFileUrl(user['selfie_path']))
                        : null,
                    child: user['selfie_path'] == null
                        ? const Icon(Icons.person, size: 30, color: Colors.blue)
                        : null,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                user['name'] ?? l10n.noName,
                                style: GoogleFonts.cairo(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isActive ? Colors.blueGrey[800] : Colors.grey[600],
                                ),
                              ),
                            ),
                            if (!isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  l10n.userBanned,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: onDelete,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              user['phone'] ?? l10n.noPhone,
                              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isVolunteer) ...[
                const Divider(height: 24, thickness: 1),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      avgRating != null && avgRating > 0 ? avgRating.toStringAsFixed(1) : l10n.other,
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    Text(
                      ' ($ratingsCount ${l10n.ratings})',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isActive ? Colors.red : Colors.green,
                        side: BorderSide(color: isActive ? Colors.red : Colors.green),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: onToggleStatus,
                      icon: Icon(isActive ? Icons.block : Icons.check_circle_outline, size: 18),
                      label: Text(
                        isActive ? l10n.banUserAction : l10n.unbanUserAction,
                        style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isActive ? Colors.red : Colors.green,
                      side: BorderSide(color: isActive ? Colors.red : Colors.green),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onToggleStatus,
                    icon: Icon(isActive ? Icons.block : Icons.check_circle_outline, size: 18),
                    label: Text(
                      isActive ? l10n.banUserAction : l10n.unbanUserAction,
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
