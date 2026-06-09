import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_cubit.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_user_details_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

const Color _kPrimaryTeal = Color(0xFF00897B);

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
    final bool isVerified = isVolunteer && (user['is_verified'] ?? false);
    final double? avgRating = isVolunteer && user['avg_rating'] != null
        ? double.tryParse(user['avg_rating'].toString())
        : null;
    final int ratingsCount = isVolunteer && user['ratings_count'] != null
        ? int.tryParse(user['ratings_count'].toString()) ?? 0
        : 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // ── Avatar ──────────────────────────────────────────────────
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _kPrimaryTeal.withValues(alpha: 0.12),
                    backgroundImage: user['selfie_path'] != null
                        ? NetworkImage(
                            ApiConstants.getUploadedFileUrl(user['selfie_path']))
                        : null,
                    child: user['selfie_path'] == null
                        ? Icon(Icons.person,
                            size: 28,
                            color: _kPrimaryTeal.withValues(alpha: 0.7))
                        : null,
                  ),
                  // Banned badge overlay
                  if (!isActive)
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.block,
                            size: 12, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // ── Name + Phone ─────────────────────────────────────────────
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
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isActive
                                  ? const Color(0xFF263238)
                                  : Colors.grey[500],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Verified / Unverified badge for volunteers
                        if (isVolunteer) ...[
                          const SizedBox(width: 6),
                          _VerifiedBadge(isVerified: isVerified),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone_outlined,
                            size: 13, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          user['phone'] ?? l10n.noPhone,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    // Rating row for volunteers
                    if (isVolunteer &&
                        avgRating != null &&
                        avgRating > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 14, color: Colors.amber),
                          const SizedBox(width: 3),
                          Text(
                            '${avgRating.toStringAsFixed(1)} ($ratingsCount ${l10n.ratings})',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // ── Ban/Unban icon button ────────────────────────────────────
              Tooltip(
                message: isActive ? l10n.banUserAction : l10n.unbanUserAction,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onToggleStatus,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.red.withValues(alpha: 0.08)
                          : Colors.green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isActive ? Icons.lock_outline : Icons.lock_open_outlined,
                      size: 20,
                      color: isActive ? Colors.red[600] : Colors.green[600],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // ── Navigate chevron ─────────────────────────────────────────
              Icon(Icons.chevron_left,
                  size: 20, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small badge widget shown on volunteer tiles.
class _VerifiedBadge extends StatelessWidget {
  final bool isVerified;
  const _VerifiedBadge({required this.isVerified});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isVerified
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isVerified
              ? Colors.green.withValues(alpha: 0.5)
              : Colors.grey.withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: Text(
        isVerified ? 'موثق ✓' : 'غير موثق',
        style: GoogleFonts.cairo(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isVerified ? Colors.green[700] : Colors.grey[600],
        ),
      ),
    );
  }
}
