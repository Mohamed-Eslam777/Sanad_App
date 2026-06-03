import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/data/repositories/report_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_state.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Public-facing profile screen — displays user info, ratings, and reviews.
///
/// All data fetching and review deletion are managed by [PublicProfileCubit].
/// This widget is purely presentational.
class PublicProfileScreen extends StatefulWidget {
  final int userId;
  final String? currentUserRole;

  /// The ID of the currently logged-in user — passed by the router so the
  /// screen knows whether to show the Report button.
  final int? currentUserId;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.currentUserRole,
    this.currentUserId,
  });

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final ReportRepository _reportRepo = locator<ReportRepository>();
  bool _isSubmittingReport = false;

  // Convenience getters to avoid 'widget.' clutter
  int get userId => widget.userId;
  String? get currentUserRole => widget.currentUserRole;
  int? get currentUserId => widget.currentUserId;

  // ── Report user ───────────────────────────────────────────────────────

  void _showReportDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.reportUserTitle,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: reasonController,
            maxLines: 4,
            autofocus: true,
            decoration: InputDecoration(
              hintText: l10n.reportReasonHint,
              hintStyle: GoogleFonts.cairo(),
              labelText: l10n.reportReasonLabel,
              labelStyle: GoogleFonts.cairo(),
              border: const OutlineInputBorder(),
            ),
            style: GoogleFonts.cairo(),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return l10n.reportReasonRequired;
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel, style: GoogleFonts.cairo()),
          ),
          StatefulBuilder(
            builder: (_, setInnerState) => ElevatedButton(
              onPressed: _isSubmittingReport
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setInnerState(() {});
                      setState(() => _isSubmittingReport = true);

                      final result = await _reportRepo.submitReport(
                        userId,
                        reasonController.text.trim(),
                      );

                      setState(() => _isSubmittingReport = false);
                      if (!context.mounted) return;
                      Navigator.pop(ctx);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            result.isSuccess
                                ? l10n.reportSubmitted
                                : '${l10n.reportFailed}: ${result.error ?? ""}',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor:
                              result.isSuccess ? Colors.green : Colors.red,
                        ),
                      );
                    },
              child: _isSubmittingReport
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.reportSubmit, style: GoogleFonts.cairo()),
            ),
          ),
        ],
      ),
    );
  }

  // ── Phone call helper ─────────────────────────────────────────────────

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorCallFailed, style: GoogleFonts.cairo())),
      );
    }
  }

  // ── Delete review confirmation ────────────────────────────────────────

  void _showDeleteConfirmDialog(BuildContext context, int reviewId) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteReviewConfirmTitle,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content:
            Text(l10n.deleteReviewConfirmMessage, style: GoogleFonts.cairo()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel, style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              context
                  .read<PublicProfileCubit>()
                  .deleteReview(reviewId: reviewId);
            },
            child: Text(l10n.yesDelete,
                style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    // Show report button only when viewing someone else's profile
    final bool canReport =
        currentUserId != null && currentUserId != userId;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.publicProfileTitle,
            style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        backgroundColor: cs.primary,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (canReport)
            IconButton(
              icon: const Icon(Icons.flag_outlined, color: Colors.white),
              tooltip: l10n.reportUser,
              onPressed: () => _showReportDialog(context),
            ),
        ],
      ),
      body: BlocConsumer<PublicProfileCubit, PublicProfileState>(
        listener: (context, state) {
          if (state.status == PublicProfileStatus.banned) {
            // Delegate to the global ban handler UI flow.
            // This triggers the same dialog + navigation as ApiService.handleBanCheck.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.userBanned, style: GoogleFonts.cairo()),
                backgroundColor: Colors.red,
              ),
            );
          }
          if (state.status == PublicProfileStatus.failure) {
            final message = state.errorMessage == 'connection_error'
                ? l10n.errorConnection
                : l10n.profileUpdateFailed;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(message, style: GoogleFonts.cairo())),
            );
          }
        },
        builder: (context, state) {
          if (state.status == PublicProfileStatus.loading ||
              state.status == PublicProfileStatus.initial) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.profileData == null) {
            return Center(
              child: Text(l10n.errorLoadingUserDetails,
                  style: GoogleFonts.cairo(fontSize: 18)),
            );
          }

          return _buildProfileContent(context, cs, l10n, state);
        },
      ),
    );
  }

  // ── Content ───────────────────────────────────────────────────────────

  Widget _buildProfileContent(
    BuildContext context,
    ColorScheme cs,
    AppLocalizations l10n,
    PublicProfileState state,
  ) {
    final data = state.profileData!;
    final reviews = data['reviews'] as List<dynamic>? ?? [];
    final avgRating = data['average_rating']?.toDouble() ?? 0.0;
    final totalReviews = data['total_reviews'] ?? 0;
    final isVolunteer = data['role'] == 'volunteer';
    final selfiePath = data['selfie_path'];
    final name = data['name'] ?? l10n.noName;
    final roleText = isVolunteer ? l10n.volunteerRole : l10n.needyRole;
    final phone = data['phone'] ?? l10n.noPhone;

    return RefreshIndicator(
      onRefresh: () => context.read<PublicProfileCubit>().fetchProfile(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: cs.primary.withValues(alpha: 0.1),
                    backgroundImage: selfiePath != null
                        ? NetworkImage(
                            ApiConstants.getUploadedFileUrl(selfiePath))
                        : null,
                    child: selfiePath == null
                        ? Icon(Icons.person, size: 60, color: cs.primary)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: GoogleFonts.cairo(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: cs.primary),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isVolunteer
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      roleText,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isVolunteer
                            ? Colors.green[800]
                            : Colors.blue[800],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _makePhoneCall(context, phone),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.phone, color: cs.primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            phone,
                            style: GoogleFonts.cairo(
                                fontSize: 18,
                                color: cs.primary,
                                decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isVolunteer) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatBox(cs, l10n.averageRating,
                            '${avgRating.toStringAsFixed(1)} ⭐', Colors.amber),
                        _buildStatBox(cs, l10n.totalReviews,
                            '$totalReviews', cs.primary),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                l10n.reviews,
                style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: cs.primary),
              ),
            ),
          ),
          if (reviews.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.speaker_notes_off_outlined,
                        size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(l10n.noReviewsYet,
                        style: GoogleFonts.cairo(
                            fontSize: 18, color: Colors.grey[600])),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(24.0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _buildReviewCard(context, reviews[index], cs, l10n),
                  childCount: reviews.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Stat box ──────────────────────────────────────────────────────────

  Widget _buildStatBox(
      ColorScheme cs, String label, String value, Color valueColor) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: valueColor)),
          const SizedBox(height: 4),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.6)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ── Review card ───────────────────────────────────────────────────────

  Widget _buildReviewCard(
    BuildContext context,
    dynamic review,
    ColorScheme cs,
    AppLocalizations l10n,
  ) {
    final int? reviewId = review['id'];
    final reviewerName = review['reviewer_name'] ?? 'مستخدم مجهول';
    final rating = review['rating'] ?? 0;
    final comment = review['comment']?.toString() ?? '';
    final createdAtStr = review['created_at'];
    final cubit = context.read<PublicProfileCubit>();
    final bool isExpanded =
        reviewId != null && cubit.expandedReviewIds.contains(reviewId);
    final bool isAdmin = currentUserRole == 'admin';

    String dateStr = '';
    if (createdAtStr != null) {
      try {
        final date = DateTime.parse(createdAtStr);
        dateStr = '${date.day}/${date.month}/${date.year}';
      } catch (_) {}
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    reviewerName,
                    style: GoogleFonts.cairo(
                        fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  children: [
                    Text(dateStr,
                        style: GoogleFonts.cairo(
                            fontSize: 12, color: Colors.grey[600])),
                    if (isAdmin && reviewId != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_forever,
                            color: Colors.red, size: 20),
                        onPressed: () =>
                            _showDeleteConfirmDialog(context, reviewId),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                5,
                (index) => Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 20,
                ),
              ),
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                comment,
                style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: cs.onSurface.withValues(alpha: 0.8),
                    height: 1.5),
                maxLines: isExpanded ? null : 3,
                overflow:
                    isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
              ),
              if (comment.length > 100 || comment.split('\n').length > 3)
                TextButton(
                  onPressed: () {
                    if (reviewId != null) {
                      context
                          .read<PublicProfileCubit>()
                          .toggleReviewExpanded(reviewId);
                    }
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(50, 30),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(
                    isExpanded ? l10n.readLess : l10n.readMore,
                    style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: cs.primary),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
