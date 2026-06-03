import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/admin/data/repositories/report_repository.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Admin-only screen that lists all user reports and allows
/// resolving or dismissing each pending report.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final ReportRepository _repo = locator<ReportRepository>();

  List<dynamic> _reports = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  // ── Data ─────────────────────────────────────────────────────────────────

  Future<void> _fetchReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _repo.getReports();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result.isSuccess) {
        _reports = result.data ?? [];
      } else {
        _errorMessage = result.error;
      }
    });
  }

  Future<void> _handleResolve(int reportId) async {
    final l10n = AppLocalizations.of(context)!;
    final notes = await _showAdminNotesDialog(context, l10n.resolveReport);
    if (notes == null) return; // user cancelled

    final result = await _repo.resolveReport(reportId, adminNotes: notes.isEmpty ? null : notes);
    if (!mounted) return;

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reportResolvedSuccess, style: GoogleFonts.cairo()),
          backgroundColor: Colors.green,
        ),
      );
      await _fetchReports();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.reportActionFailed}: ${result.error}', style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleDismiss(int reportId) async {
    final l10n = AppLocalizations.of(context)!;
    final notes = await _showAdminNotesDialog(context, l10n.dismissReport);
    if (notes == null) return; // user cancelled

    final result = await _repo.dismissReport(reportId, adminNotes: notes.isEmpty ? null : notes);
    if (!mounted) return;

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reportDismissedSuccess, style: GoogleFonts.cairo()),
          backgroundColor: Colors.blueGrey,
        ),
      );
      await _fetchReports();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.reportActionFailed}: ${result.error}', style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ── Dialogs ───────────────────────────────────────────────────────────────

  /// Shows a dialog asking for optional admin notes.
  /// Returns `null` if cancelled, otherwise the entered string (may be empty).
  Future<String?> _showAdminNotesDialog(BuildContext context, String actionLabel) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(actionLabel, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: l10n.adminNotesHint,
            hintStyle: GoogleFonts.cairo(),
            border: const OutlineInputBorder(),
          ),
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: Text(l10n.cancel, style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(l10n.reportSubmit, style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          l10n.adminReportsTitle,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.blueGrey[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchReports,
          ),
        ],
      ),
      body: _buildBody(context, cs, l10n),
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme cs, AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                l10n.errorLoadingReports,
                style: GoogleFonts.cairo(fontSize: 18, color: Colors.red[700]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _fetchReports,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retryButton, style: GoogleFonts.cairo()),
              ),
            ],
          ),
        ),
      );
    }

    if (_reports.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.report_off_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              l10n.noReportsYet,
              style: GoogleFonts.cairo(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchReports,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        itemCount: _reports.length,
        itemBuilder: (context, index) {
          return _buildReportCard(context, _reports[index], l10n);
        },
      ),
    );
  }

  // ── Report card ───────────────────────────────────────────────────────────

  Widget _buildReportCard(
    BuildContext context,
    dynamic report,
    AppLocalizations l10n,
  ) {
    final int id = report['id'] ?? 0;
    final int reporterId = report['reporter_id'] ?? 0;
    final int reportedUserId = report['reported_user_id'] ?? 0;
    final String reason = report['reason']?.toString() ?? '';
    final String status = report['status']?.toString() ?? 'pending';
    final String createdAt = report['created_at']?.toString() ?? '';
    final String? adminNotes = report['admin_notes']?.toString();

    final isPending = status == 'pending';
    final statusColor = _statusColor(status);
    final statusLabel = _statusLabel(status, l10n);

    String dateStr = '';
    if (createdAt.isNotEmpty) {
      try {
        final date = DateTime.parse(createdAt);
        dateStr = '${date.day}/${date.month}/${date.year}';
      } catch (_) {
        dateStr = createdAt;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: Report ID + status chip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '#$id',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.blueGrey[800],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor, width: 1),
                  ),
                  child: Text(
                    statusLabel,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Reporter / Reported user IDs
            _infoRow(
              Icons.person_outline,
              '${l10n.reporterIdLabel}: $reporterId',
              Colors.blueGrey,
            ),
            const SizedBox(height: 6),
            _infoRow(
              Icons.person_off_outlined,
              '${l10n.reportedUserIdLabel}: $reportedUserId',
              Colors.deepOrange,
            ),
            const SizedBox(height: 10),

            // Reason
            Text(
              reason,
              style: GoogleFonts.cairo(fontSize: 14, height: 1.5),
            ),

            // Admin notes (if any)
            if (adminNotes != null && adminNotes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.sticky_note_2_outlined, size: 16, color: Colors.amber[800]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        adminNotes,
                        style: GoogleFonts.cairo(fontSize: 12, color: Colors.amber[900]),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Date
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                dateStr,
                style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500]),
              ),
            ),

            // Action buttons — only for pending reports
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green[700],
                        side: BorderSide(color: Colors.green[700]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(l10n.resolveReport, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                      onPressed: () => _handleResolve(id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blueGrey[600],
                        side: BorderSide(color: Colors.blueGrey[300]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(l10n.dismissReport, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                      onPressed: () => _handleDismiss(id),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _infoRow(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(text, style: GoogleFonts.cairo(fontSize: 13, color: color)),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'resolved':
        return Colors.green;
      case 'dismissed':
        return Colors.blueGrey;
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String status, AppLocalizations l10n) {
    switch (status) {
      case 'resolved':
        return l10n.reportStatusResolved;
      case 'dismissed':
        return l10n.reportStatusDismissed;
      default:
        return l10n.reportStatusPending;
    }
  }
}
