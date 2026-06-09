import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_state.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/public_profile_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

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
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          l10n.userDetailsTitle,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.blueGrey[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => context.read<AdminUserDetailsCubit>().fetchUserDetails(),
          ),
        ],
      ),
      body: BlocConsumer<AdminUserDetailsCubit, AdminUserDetailsState>(
        listener: (context, state) {
          if (state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.green,
                content: Text(
                  state.successMessage!,
                  style: GoogleFonts.cairo(color: Colors.white),
                ),
              ),
            );
            context.read<AdminUserDetailsCubit>().clearSuccess();
          }
          if (state.errorMessage != null &&
              state.status != AdminUserDetailsStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.red,
                content: Text(
                  state.errorMessage!,
                  style: GoogleFonts.cairo(color: Colors.white),
                ),
              ),
            );
            context.read<AdminUserDetailsCubit>().clearError();
          }
        },
        builder: (context, state) {
          if (state.status == AdminUserDetailsStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state.status == AdminUserDetailsStatus.error) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    state.errorMessage ?? l10n.errorLoadingUserDetails,
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => context.read<AdminUserDetailsCubit>().fetchUserDetails(),
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retryButton, style: GoogleFonts.cairo()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey[800],
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          } else if (state.status == AdminUserDetailsStatus.loaded && state.userDetails != null) {
            final userDetails = state.userDetails!;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildUserInfoCard(context, userDetails),
                  const SizedBox(height: 16),
                  _buildImagesSection(context, userDetails),
                  const SizedBox(height: 16),
                  _buildStatisticsCard(context, userDetails),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildUserInfoCard(BuildContext context, Map<String, dynamic> userDetails) {
    final l10n = AppLocalizations.of(context)!;
    final bool isActive = userDetails['is_active'] ?? true;
    final String role = userDetails['role'] ?? '';
    final String roleLabel = role == 'volunteer' ? l10n.volunteer : l10n.individual;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.blueGrey.withValues(alpha: 0.1),
                  backgroundImage: userDetails['selfie_path'] != null
                      ? NetworkImage(ApiConstants.getUploadedFileUrl(userDetails['selfie_path']))
                      : null,
                  child: userDetails['selfie_path'] == null
                      ? const Icon(Icons.person, size: 40, color: Colors.blueGrey)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              userDetails['name'] ?? l10n.noName,
                              style: GoogleFonts.cairo(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey[800],
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive ? Colors.green : Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isActive ? l10n.activeStatus : l10n.userBanned,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: role == 'volunteer'
                              ? Colors.blue.withValues(alpha: 0.1)
                              : Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          roleLabel,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: role == 'volunteer' ? Colors.blue[800] : Colors.orange[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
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
                  icon: const Icon(Icons.public, size: 18),
                  label: Text("الملف العام", style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ],
            ),
            const Divider(height: 32, thickness: 1),
            _buildInfoRow(Icons.email, l10n.emailLabel, userDetails['email'] ?? l10n.other),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.phone, l10n.phoneNumber, userDetails['phone'] ?? l10n.other),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.cake, l10n.age, userDetails['age']?.toString() ?? l10n.other),
            const SizedBox(height: 12),
            _buildInfoRow(
                Icons.person_outline,
                l10n.gender,
                userDetails['gender'] == 'male'
                    ? l10n.male
                    : userDetails['gender'] == 'female'
                        ? l10n.female
                        : l10n.other),
            if (userDetails['disability_type'] != null &&
                userDetails['disability_type'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoRow(Icons.accessible, l10n.disabilityType, userDetails['disability_type']),
            ],
            // ── Verify button: volunteers who are not yet verified ──────────
            if (userDetails['role'] == 'volunteer' &&
                userDetails['is_verified'] == false) ...[
              const SizedBox(height: 20),
              const Divider(thickness: 1),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(
                          'توثيق المتطوع',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                        ),
                        content: Text(
                          'هل تريد توثيق هذا المتطوع؟ سيتمكن من الظهور في قائمة المتطوعين الموثقين.',
                          style: GoogleFonts.cairo(),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text('إلغاء', style: GoogleFonts.cairo()),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(
                              'توثيق',
                              style: GoogleFonts.cairo(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
                  icon: const Icon(Icons.verified_user, color: Colors.white),
                  label: Text(
                    'توثيق المتطوع',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blueGrey[600]),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 15,
              color: Colors.blueGrey[800],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImagesSection(BuildContext context, Map<String, dynamic> userDetails) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.documentsAndImages,
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.blueGrey[800],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildImageCard(
                context: context,
                title: l10n.idCardPhoto,
                imagePath: userDetails['id_card_path'],
                icon: Icons.credit_card,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildImageCard(
                context: context,
                title: l10n.personalPhoto,
                imagePath: userDetails['selfie_path'],
                icon: Icons.person,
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
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: hasImage ? () => _showFullScreenImage(context, imagePath, title) : null,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[700],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: hasImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          ApiConstants.getUploadedFileUrl(imagePath),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image, size: 40, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text(
                                    AppLocalizations.of(context)!.imageLoadFailed,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, size: 40, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            Text(
                              AppLocalizations.of(context)!.noImage,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              if (hasImage) ...[
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.tapToViewFull,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: Colors.blue[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imagePath, String title) {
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
                            ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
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
                          const Icon(Icons.broken_image, size: 80, color: Colors.white54),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(context)!.imageLoadFailed,
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              color: Colors.white,
                            ),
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
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCard(BuildContext context, Map<String, dynamic> userDetails) {
    final l10n = AppLocalizations.of(context)!;
    final String role = userDetails['role'] ?? '';

    if (role == 'volunteer') {
      return Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.volunteerStats,
                style: GoogleFonts.cairo(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    icon: Icons.star,
                    label: l10n.ratingLabel,
                    value: userDetails['average_rating']?.toStringAsFixed(1) ?? '0.0',
                    color: Colors.amber,
                  ),
                  _buildStatItem(
                    icon: Icons.rate_review,
                    label: l10n.ratingsCount(10).replaceAll(RegExp(r'\d+'), '').trim(),
                    value: userDetails['total_ratings']?.toString() ?? '0',
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    icon: Icons.assignment_turned_in,
                    label: l10n.acceptedRequests,
                    value: userDetails['total_accepted_requests']?.toString() ?? '0',
                    color: Colors.green,
                  ),
                  _buildStatItem(
                    icon: Icons.check_circle,
                    label: l10n.completedRequests,
                    value: userDetails['completed_requests']?.toString() ?? '0',
                    color: Colors.teal,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      return Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.individualStats,
                style: GoogleFonts.cairo(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    icon: Icons.help,
                    label: l10n.totalRequests,
                    value: userDetails['total_requests']?.toString() ?? '0',
                    color: Colors.orange,
                  ),
                  _buildStatItem(
                    icon: Icons.assignment_turned_in,
                    label: l10n.acceptedRequests,
                    value: userDetails['accepted_requests']?.toString() ?? '0',
                    color: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    icon: Icons.check_circle,
                    label: l10n.completedRequests,
                    value: userDetails['completed_requests']?.toString() ?? '0',
                    color: Colors.teal,
                  ),
                  _buildStatItem(
                    icon: Icons.cancel,
                    label: l10n.cancelledRequests,
                    value: userDetails['cancelled_requests']?.toString() ?? '0',
                    color: Colors.red,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.blueGrey[800],
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
