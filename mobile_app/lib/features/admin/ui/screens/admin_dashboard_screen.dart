import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_state.dart';
import 'package:mobile_app/features/admin/ui/widgets/admin_stat_card.dart';
import 'package:mobile_app/features/admin/ui/widgets/admin_user_list_tile.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showDeleteDialog(BuildContext context, int userId, String userName) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text(l10n.deleteUserTitle, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          l10n.confirmDeleteUser(userName),
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel, style: GoogleFonts.cairo(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AdminDashboardCubit>().deleteUser(userId);
            },
            child: Text(l10n.deleteUserTitle, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          l10n.adminPanelTitle,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.blueGrey[800],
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
            onPressed: () => context.read<AdminDashboardCubit>().fetchData(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 14),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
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
                content: Text(state.successMessage!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                backgroundColor: Colors.green,
              ),
            );
            context.read<AdminDashboardCubit>().clearMessages();
          }
        },
        builder: (context, state) {
          if (state.status == AdminDashboardStatus.loading && state.statistics == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final stats = state.statistics;
          final volunteers = state.volunteers;
          final individuals = state.individuals;

          return Column(
            children: [
              if (stats != null)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blueGrey[700]!, Colors.blueGrey[900]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.platformStats,
                        style: GoogleFonts.cairo(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          AdminStatCard(
                            label: l10n.totalUsers,
                            value: stats['total_users'].toString(),
                            icon: Icons.people,
                            color: Colors.blue,
                          ),
                          AdminStatCard(
                            label: l10n.totalRequests,
                            value: stats['total_requests'].toString(),
                            icon: Icons.help_outline,
                            color: Colors.green,
                          ),
                          AdminStatCard(
                            label: l10n.bannedUsers,
                            value: stats['banned_users'].toString(),
                            icon: Icons.block,
                            color: Colors.red,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildUserList(context, volunteers, true),
                    _buildUserList(context, individuals, false),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUserList(BuildContext context, List<dynamic> users, bool isVolunteer) {
    final l10n = AppLocalizations.of(context)!;
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              isVolunteer ? l10n.noVolunteersYet : l10n.noIndividualsYet,
              style: GoogleFonts.cairo(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 20),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index] as Map<String, dynamic>;
        final bool isActive = user['is_active'] ?? true;
        return AdminUserListTile(
          user: user,
          isVolunteer: isVolunteer,
          onDelete: () => _showDeleteDialog(context, user['id'], user['name'] ?? l10n.noName),
          onToggleStatus: () {
            context.read<AdminDashboardCubit>().toggleUserStatus(user['id'], isActive);
          },
        );
      },
    );
  }
}
