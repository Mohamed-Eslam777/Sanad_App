import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_state.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/public_profile_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

const Color _kPrimary = Color(0xFF00897B);
const Color _kAppBarBg = Color(0xFF00695C);

class AdminUserDetailsScreen extends StatelessWidget {
  final int userId;
  final String userName;

  const AdminUserDetailsScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        title: Text(
          l10n.userDetailsTitle,
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: _kAppBarBg,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () =>
                context.read<AdminUserDetailsCubit>().fetchUserDetails(),
          ),
        ],
      ),
      body: BlocConsumer<AdminUserDetailsCubit, AdminUserDetailsState>(
        listener: (context, state) {
          if (state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.green,
                content: Text(state.successMessage!,
                    style: GoogleFonts.cairo(color: Colors.white)),
              ),
            );
            context.read<AdminUserDetailsCubit>().clearSuccess();
          }
          if (state.errorMessage != null &&
              state.status != AdminUserDetailsStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.red,
                content: Text(state.errorMessage!,
                    style: GoogleFonts.cairo(color: Colors.white)),
              ),
            );
            context.read<AdminUserDetailsCubit>().clearError();
          }
        },
        builder: (context, state) {
          if (state.status == AdminUserDetailsStatus.loading) {
            return const Center(
                child: CircularProgressIndicator(color: _kPrimary));
          } else if (state.status == AdminUserDetailsStatus.error) {
            return _buildErrorState(context, state, l10n);
          } else if (state.status == AdminUserDetailsStatus.loaded &&
              state.userDetails != null) {
            final userDetails = state.userDetails!;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(context, userDetails, l10n),
                  const SizedBox(height: 14),
                  _buildInfoCard(context, userDetails, l10n),
                  const SizedBox(height: 14),
                  _buildDocumentsSection(context, userDetails, l10n),
                  const SizedBox(height: 14),
                  _buildStatisticsCard(context, userDetails, l10n),
                  const SizedBox(height: 14),
                  _buildActionButtons(context, userDetails, l10n),
                  const SizedBox(height: 24),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  // ── Error state ──────────────────────────────────────────────────────────
  Widget _buildErrorState(BuildContext context, AdminUserDetailsState state,
      AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 72, color: Colors.red[200]),
            const SizedBox(height: 16),
            Text(
              state.errorMessage ?? l10n.errorLoadingUserDetails,
              style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<AdminUserDetailsCubit>().fetchUserDetails(),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retryButton, style: GoogleFonts.cairo()),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header card: avatar + name + role + status ───────────────────────────
  Widget _buildHeaderCard(BuildContext context,
      Map<String, dynamic> userDetails, AppLocalizations l10n) {
    final bool isActive = userDetails['is_active'] ?? true;
    final String role = userDetails['role'] ?? '';
    final bool isVerified = userDetails['is_verified'] ?? false;
    final bool isVolunteer = role == 'volunteer';
    final String roleLabel = isVolunteer ? l10n.volunteer : l10n.individual;

    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // Avatar
            Hero(
              tag: 'admin_avatar_$userId',
              child: CircleAvatar(
                radius: 38,
                backgroundColor: _kPrimary.withValues(alpha: 0.12),
                backgroundImage: userDetails['selfie_path'] != null
                    ? NetworkImage(ApiConstants.getUploadedFileUrl(
                        userDetails['selfie_path']))
                    : null,
                child: userDetails['selfie_path'] == null
                    ? Icon(Icons.person, size: 38,
                        color: _kPrimary.withValues(alpha: 0.7))
                    : null,
              ),
            ),
            const SizedBox(width: 16),

            // Name + badges
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userDetails['name'] ?? l10n.noName,
                    style: GoogleFonts.cairo(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1B2D2A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      // Role badge
                      _Badge(
                        label: roleLabel,
                        bgColor: isVolunteer
                            ? const Color(0xFFE0F2F1)
                            : const Color(0xFFFFF3E0),
                        textColor: isVolunteer
                            ? _kPrimary
                            : Colors.orange[800]!,
                      ),
                      // Active/Banned badge
                      _Badge(
                        label: isActive ? l10n.activeStatus : l10n.userBanned,
                        bgColor: isActive
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFFFEBEE),
                        textColor: isActive
                            ? Colors.green[700]!
                            : Colors.red[700]!,
                      ),
                      // Verified badge (volunteers only)
                      if (isVolunteer)
                        _Badge(
                          label: isVerified ? 'موثق ✓' : 'غير موثق',
                          bgColor: isVerified
                              ? const Color(0xFFE8F5E9)
                              : Colors.grey.shade100,
                          textColor: isVerified
                              ? Colors.green[700]!
                              : Colors.grey[600]!,
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Public profile button
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.public_outlined),
                  color: _kPrimary,
                  tooltip: 'الملف العام',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider(
                          create: (_) => PublicProfileCubit(
                            repository: locator<ProfileRepository>(),
                            userId: userId,
                          ),
                          child: PublicProfileScreen(
                            userId: userId,
                            currentUserRole: 'admin',
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Text(
                  'الملف العام',
                  style: GoogleFonts.cairo(
                      fontSize: 10, color: _kPrimary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Info card: email, phone, age, gender ────────────────────────────────
  Widget _buildInfoCard(BuildContext context,
      Map<String, dynamic> userDetails, AppLocalizations l10n) {
    final String genderStr = userDetails['gender'] == 'male'
        ? l10n.male
        : userDetails['gender'] == 'female'
            ? l10n.female
            : l10n.other;
    final bool hasDisability = userDetails['disability_type'] != null &&
        userDetails['disability_type'].toString().isNotEmpty;

    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: [
            _InfoTile(
              icon: Icons.email_outlined,
              label: l10n.emailLabel,
              value: userDetails['email'] ?? l10n.other,
            ),
            _InfoTile(
              icon: Icons.phone_outlined,
              label: l10n.phoneNumber,
              value: userDetails['phone'] ?? l10n.other,
            ),
            _InfoTile(
              icon: Icons.cake_outlined,
              label: l10n.age,
              value: userDetails['age']?.toString() ?? l10n.other,
            ),
            _InfoTile(
              icon: Icons.person_outline,
              label: l10n.gender,
              value: genderStr,
              isLast: !hasDisability,
            ),
            if (hasDisability)
              _InfoTile(
                icon: Icons.accessible_outlined,
                label: l10n.disabilityType,
                value: userDetails['disability_type'].toString(),
                isLast: true,
              ),
          ],
        ),
      ),
    );
  }

  // ── Documents section ────────────────────────────────────────────────────
  Widget _buildDocumentsSection(BuildContext context,
      Map<String, dynamic> userDetails, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            l10n.documentsAndImages,
            style: GoogleFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1B2D2A),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildImageCard(
                context: context,
                title: l10n.idCardPhoto,
                imagePath: userDetails['id_card_path'],
                icon: Icons.credit_card_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildImageCard(
                context: context,
                title: l10n.personalPhoto,
                imagePath: userDetails['selfie_path'],
                icon: Icons.person_outline,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImageCard({
    required BuildContext context,
    required String title,
    required String? imagePath,
    required IconData icon,
  }) {
    final bool hasImage = imagePath != null && imagePath.isNotEmpty;

    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasImage
            ? () => _showFullScreenImage(context, imagePath, title)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Label bar
            Container(
              color: _kPrimary.withValues(alpha: 0.08),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: _kPrimary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _kPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Image
            SizedBox(
              height: 140,
              child: hasImage
                  ? Image.network(
                      ApiConstants.getUploadedFileUrl(imagePath),
                      fit: BoxFit.cover,
                      loadingBuilder: (ctx, child, progress) {
                        if (progress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            color: _kPrimary,
                            value: progress.expectedTotalBytes != null
                                ? progress.cumulativeBytesLoaded /
                                    progress.expectedTotalBytes!
                                : null,
                          ),
                        );
                      },
                      errorBuilder: (ctx, err, st) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image,
                                size: 36, color: Colors.grey[300]),
                            const SizedBox(height: 6),
                            Text(
                              AppLocalizations.of(ctx)!.imageLoadFailed,
                              style: GoogleFonts.cairo(
                                  fontSize: 11, color: Colors.grey[400]),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 36, color: Colors.grey[300]),
                          const SizedBox(height: 6),
                          Text(
                            AppLocalizations.of(context)!.noImage,
                            style: GoogleFonts.cairo(
                                fontSize: 11, color: Colors.grey[400]),
                          ),
                        ],
                      ),
                    ),
            ),
            if (hasImage)
              Container(
                color: _kPrimary.withValues(alpha: 0.06),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.open_in_full,
                        size: 12, color: _kPrimary.withValues(alpha: 0.7)),
                    const SizedBox(width: 4),
                    Text(
                      AppLocalizations.of(context)!.tapToViewFull,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: _kPrimary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showFullScreenImage(
      BuildContext context, String imagePath, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(
                  ApiConstants.getUploadedFileUrl(imagePath),
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.white,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.broken_image,
                              size: 80, color: Colors.white54),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(context)!.imageLoadFailed,
                            style: GoogleFonts.cairo(
                                fontSize: 16, color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Statistics card ──────────────────────────────────────────────────────
  Widget _buildStatisticsCard(BuildContext context,
      Map<String, dynamic> userDetails, AppLocalizations l10n) {
    final String role = userDetails['role'] ?? '';

    final List<_StatGridItem> items = role == 'volunteer'
        ? [
            _StatGridItem(
              icon: Icons.star_rounded,
              label: l10n.ratingLabel,
              value: userDetails['average_rating']?.toStringAsFixed(1) ?? '0.0',
              color: Colors.amber,
            ),
            _StatGridItem(
              icon: Icons.rate_review_outlined,
              label: l10n.ratingsCount(10)
                  .replaceAll(RegExp(r'\d+'), '')
                  .trim(),
              value: userDetails['total_ratings']?.toString() ?? '0',
              color: Colors.blue,
            ),
            _StatGridItem(
              icon: Icons.assignment_turned_in_outlined,
              label: l10n.acceptedRequests,
              value:
                  userDetails['total_accepted_requests']?.toString() ?? '0',
              color: Colors.green,
            ),
            _StatGridItem(
              icon: Icons.check_circle_outline,
              label: l10n.completedRequests,
              value: userDetails['completed_requests']?.toString() ?? '0',
              color: _kPrimary,
            ),
          ]
        : [
            _StatGridItem(
              icon: Icons.help_outline_rounded,
              label: l10n.totalRequests,
              value: userDetails['total_requests']?.toString() ?? '0',
              color: Colors.orange,
            ),
            _StatGridItem(
              icon: Icons.assignment_turned_in_outlined,
              label: l10n.acceptedRequests,
              value: userDetails['accepted_requests']?.toString() ?? '0',
              color: Colors.green,
            ),
            _StatGridItem(
              icon: Icons.check_circle_outline,
              label: l10n.completedRequests,
              value: userDetails['completed_requests']?.toString() ?? '0',
              color: _kPrimary,
            ),
            _StatGridItem(
              icon: Icons.cancel_outlined,
              label: l10n.cancelledRequests,
              value: userDetails['cancelled_requests']?.toString() ?? '0',
              color: Colors.red,
            ),
          ];

    final String sectionTitle =
        role == 'volunteer' ? l10n.volunteerStats : l10n.individualStats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            sectionTitle,
            style: GoogleFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1B2D2A),
            ),
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: items
              .map((item) => Card(
                    elevation: 2,
                    shadowColor: Colors.black12,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: item.color.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(item.icon,
                                color: item.color, size: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.value,
                                  style: GoogleFonts.cairo(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: item.color,
                                  ),
                                ),
                                Text(
                                  item.label,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  // ── Action buttons ───────────────────────────────────────────────────────
  Widget _buildActionButtons(BuildContext context,
      Map<String, dynamic> userDetails, AppLocalizations l10n) {
    final bool isActive = userDetails['is_active'] ?? true;
    final bool isVolunteer = userDetails['role'] == 'volunteer';
    final bool isVerified = userDetails['is_verified'] ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Verify volunteer button — only for unverified volunteers
        if (isVolunteer && !isVerified)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    title: Text('توثيق المتطوع',
                        style:
                            GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    content: Text(
                      'هل تريد توثيق هذا المتطوع؟ سيتمكن من الظهور في قائمة المتطوعين الموثقين.',
                      style: GoogleFonts.cairo(),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('إلغاء', style: GoogleFonts.cairo()),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('توثيق',
                            style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  context
                      .read<AdminUserDetailsCubit>()
                      .verifyVolunteer(userDetails['id']);
                }
              },
              icon: const Icon(Icons.verified_user_outlined,
                  color: Colors.white),
              label: Text(
                'توثيق المتطوع',
                style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 1,
              ),
            ),
          ),

        // Ban / Unban toggle button
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ElevatedButton.icon(
            onPressed: () async {
              final label =
                  isActive ? l10n.banUserAction : l10n.unbanUserAction;
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: Text(label,
                      style:
                          GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  content: Text(
                    isActive
                        ? 'هل تريد حظر هذا المستخدم؟'
                        : 'هل تريد فك حظر هذا المستخدم؟',
                    style: GoogleFonts.cairo(),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l10n.cancel, style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isActive ? Colors.red[700] : Colors.green[700],
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(label,
                          style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                // Use dashboard cubit which is still in scope above the nav stack
                context
                    .read<AdminDashboardCubit>()
                    .toggleUserStatus(userDetails['id'], isActive);
              }
            },
            icon: Icon(
              isActive ? Icons.lock_outlined : Icons.lock_open_outlined,
              color: Colors.white,
            ),
            label: Text(
              isActive ? l10n.banUserAction : l10n.unbanUserAction,
              style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isActive ? Colors.red[600] : Colors.green[600],
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 1,
            ),
          ),
        ),

        // Delete account — outlined red with confirmation
        OutlinedButton.icon(
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Colors.red),
                    const SizedBox(width: 8),
                    Text(l10n.deleteUserTitle,
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                content: Text(
                  l10n.confirmDeleteUser(
                      userDetails['name'] ?? l10n.noName),
                  style: GoogleFonts.cairo(),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child:
                        Text(l10n.cancel, style: GoogleFonts.cairo()),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.deleteUserTitle,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
            if (confirmed == true && context.mounted) {
              context
                  .read<AdminDashboardCubit>()
                  .deleteUser(userDetails['id']);
              Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          label: Text(
            l10n.deleteUserTitle,
            style: GoogleFonts.cairo(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}

// ── Small reusable badge ────────────────────────────────────────────────────
class _Badge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _Badge({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ── Info row (ListTile style) ───────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kPrimary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: _kPrimary),
          ),
          title: Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 15,
              color: const Color(0xFF1B2D2A),
              fontWeight: FontWeight.w600,
            ),
          ),
          dense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 60, endIndent: 16),
      ],
    );
  }
}

// ── Stat grid item data model ──────────────────────────────────────────────
class _StatGridItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatGridItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
}
