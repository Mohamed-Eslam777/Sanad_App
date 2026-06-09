import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_state.dart';
import 'package:mobile_app/features/admin/ui/widgets/admin_user_list_tile.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _kPrimary = Color(0xFF00897B);
const Color _kAppBarBg = Color(0xFF00695C);

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _volunteerSearch = TextEditingController();
  final TextEditingController _individualSearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _volunteerSearch.dispose();
    _individualSearch.dispose();
    super.dispose();
  }

  // ── Logout ────────────────────────────────────────────────────────────
  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'تسجيل الخروج',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل تريد تسجيل الخروج؟',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'إلغاء',
              style: GoogleFonts.cairo(
                  color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'تسجيل الخروج',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('user_id');
      if (context.mounted) context.go('/login');
    }
  }

  // ── Delete confirmation dialog ─────────────────────────────────────────
  void _showDeleteDialog(BuildContext context, int userId, String userName) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text(l10n.deleteUserTitle,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          l10n.confirmDeleteUser(userName),
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel,
                style: GoogleFonts.cairo(
                    color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AdminDashboardCubit>().deleteUser(userId);
            },
            child: Text(l10n.deleteUserTitle,
                style: GoogleFonts.cairo(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        title: Text(
          l10n.adminPanelTitle,
          style:
              GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: _kAppBarBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined, color: Colors.white),
            tooltip: l10n.reportsManagement,
            onPressed: () => context.push('/admin/reports'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () =>
                context.read<AdminDashboardCubit>().fetchData(),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'تسجيل الخروج',
            onPressed: () => _logout(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle:
              GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 14),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: l10n.volunteersTab),
            Tab(text: l10n.individualsTab),
          ],
        ),
      ),
      body: BlocConsumer<AdminDashboardCubit, AdminDashboardState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!, style: GoogleFonts.cairo()),
                backgroundColor: Colors.red,
              ),
            );
            context.read<AdminDashboardCubit>().clearMessages();
          }
          if (state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.successMessage!,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                backgroundColor: Colors.green,
              ),
            );
            context.read<AdminDashboardCubit>().clearMessages();
          }
        },
        builder: (context, state) {
          if (state.status == AdminDashboardStatus.loading &&
              state.statistics == null) {
            return Center(
              child:
                  CircularProgressIndicator(color: _kPrimary),
            );
          }

          final stats = state.statistics;
          final volunteers = state.volunteers;
          final individuals = state.individuals;

          return Column(
            children: [
              // ── Statistics Section ───────────────────────────────────────
              if (stats != null) _StatsSection(stats: stats, l10n: l10n),

              // ── Tab content ──────────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildUserTab(
                      context: context,
                      users: volunteers,
                      isVolunteer: true,
                      searchController: _volunteerSearch,
                      emptyLabel: l10n.noVolunteersYet,
                      l10n: l10n,
                    ),
                    _buildUserTab(
                      context: context,
                      users: individuals,
                      isVolunteer: false,
                      searchController: _individualSearch,
                      emptyLabel: l10n.noIndividualsYet,
                      l10n: l10n,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUserTab({
    required BuildContext context,
    required List<dynamic> users,
    required bool isVolunteer,
    required TextEditingController searchController,
    required String emptyLabel,
    required AppLocalizations l10n,
  }) {
    return StatefulBuilder(
      builder: (context, setInnerState) {
        final query = searchController.text.trim().toLowerCase();
        final filtered = query.isEmpty
            ? users
            : users.where((u) {
                final name =
                    (u as Map<String, dynamic>)['name']?.toString().toLowerCase() ??
                        '';
                return name.contains(query);
              }).toList();

        return Column(
          children: [
            // ── Search bar ───────────────────────────────────────────────
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: TextField(
                controller: searchController,
                textDirection: TextDirection.rtl,
                onChanged: (_) => setInnerState(() {}),
                style: GoogleFonts.cairo(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم المستخدم...',
                  hintStyle:
                      GoogleFonts.cairo(color: Colors.grey[400], fontSize: 14),
                  prefixIcon:
                      const Icon(Icons.search, color: Color(0xFF00897B)),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            searchController.clear();
                            setInnerState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: _kPrimary, width: 1.5),
                  ),
                ),
              ),
            ),

            // ── List ────────────────────────────────────────────────────
            Expanded(
              child: _buildUserList(
                  context, filtered, isVolunteer, emptyLabel, l10n),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUserList(
    BuildContext context,
    List<dynamic> users,
    bool isVolunteer,
    String emptyLabel,
    AppLocalizations l10n,
  ) {
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 72, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              emptyLabel,
              style:
                  GoogleFonts.cairo(fontSize: 17, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index] as Map<String, dynamic>;
        final bool isActive = user['is_active'] ?? true;
        return AdminUserListTile(
          user: user,
          isVolunteer: isVolunteer,
          onDelete: () => _showDeleteDialog(
              context, user['id'], user['name'] ?? l10n.noName),
          onToggleStatus: () {
            context
                .read<AdminDashboardCubit>()
                .toggleUserStatus(user['id'], isActive);
          },
        );
      },
    );
  }
}

// ── Statistics Banner ──────────────────────────────────────────────────────
class _StatsSection extends StatelessWidget {
  final Map<String, dynamic> stats;
  final AppLocalizations l10n;

  const _StatsSection({required this.stats, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _StatChip(
            label: l10n.totalUsers,
            value: stats['total_users'].toString(),
            icon: Icons.people_alt_rounded,
            iconBg: const Color(0xFFE0F2F1),
            iconColor: _kPrimary,
            valueColor: _kPrimary,
          ),
          _VerticalDivider(),
          _StatChip(
            label: l10n.totalRequests,
            value: stats['total_requests'].toString(),
            icon: Icons.help_outline_rounded,
            iconBg: const Color(0xFFFFF3E0),
            iconColor: Colors.orange[700]!,
            valueColor: Colors.orange[700]!,
          ),
          _VerticalDivider(),
          _StatChip(
            label: l10n.bannedUsers,
            value: stats['banned_users'].toString(),
            icon: Icons.block_rounded,
            iconBg: const Color(0xFFFFEBEE),
            iconColor: Colors.red[600]!,
            valueColor: Colors.red[600]!,
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 1,
      color: Colors.grey.withValues(alpha: 0.15),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color valueColor;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
