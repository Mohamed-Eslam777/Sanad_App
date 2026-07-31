import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/services/location_service.dart';
import 'package:mobile_app/core/utils/accessibility_mixin.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_cubit.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_state.dart';
import 'package:mobile_app/features/individual/ui/widgets/create_request_dialog.dart';
import 'package:mobile_app/features/individual/ui/widgets/individual_request_card.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/profile_settings_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/dialogs/rating_dialog.dart';
import 'package:mobile_app/shared/models/user_model.dart';

class IndividualDashboard extends StatefulWidget {
  final UserModel user;
  const IndividualDashboard({super.key, required this.user});

  @override
  State<IndividualDashboard> createState() => _IndividualDashboardState();
}

class _IndividualDashboardState extends State<IndividualDashboard> with AccessibilityMixin {
  @override
  String get screenAnnouncement =>
      'لوحة تحكم الفرد. يمكنك إنشاء طلب مساعدة جديد أو متابعة طلباتك الحالية.';

  void _showCreateRequestDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => CreateRequestDialog(
        onSubmit: (requestType, description, location) async {
          final position = await LocationService().getCurrentLocationWithDialog(context);
          if (!context.mounted) return;

          context.read<IndividualDashboardCubit>().createHelpRequest(
                requestType: requestType,
                description: description,
                location: location,
                latitude: position?.latitude,
                longitude: position?.longitude,
              );
        },
      ),
    );
  }

  Future<void> _handleCancelRequest(BuildContext context, int requestId, String status) async {
    final l10n = AppLocalizations.of(context)!;
    String dialogContent = status == "accepted" ? l10n.confirmCancelAcceptedMessage : l10n.confirmCancelMessage;

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Flexible(
              child: Text(l10n.confirmCancelTitle, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Text(dialogContent, style: GoogleFonts.cairo()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.back, style: GoogleFonts.cairo(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.yesCancel, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      context.read<IndividualDashboardCubit>().cancelRequest(requestId);
    }
  }

  Future<void> _handleCompleteRequest(BuildContext context, int requestId, int volunteerId, String volunteerName) async {
    final cubit = context.read<IndividualDashboardCubit>();

    // 1. Call the repository directly — no stream listening, no race conditions.
    final result = await locator<IndividualRepository>().completeRequest(requestId);

    if (!context.mounted) return;

    if (result.isSuccess) {
      // 3. Refresh dashboard in background so the list reflects COMPLETED status.
      cubit.fetchDashboardData();

      // 4. Show rating dialog immediately after the backend confirms success.
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => RatingDialog(
          requestId: requestId,
          volunteerId: volunteerId,
          volunteerName: volunteerName,
        ),
      );
    } else {
      // Show error directly — the cubit has no public setError method and
      // emitting from UI is incorrect. A SnackBar is the right approach here
      // because this error path is triggered by a direct repository call, not
      // through the cubit, so it never reaches BlocConsumer's listener.
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          result.error ?? 'حدث خطأ أثناء إكمال الطلب',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red,
      ));
      cubit.fetchDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<IndividualDashboardCubit, IndividualDashboardState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!, style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
            ),
          );
          context.read<IndividualDashboardCubit>().clearMessages();
        }
        if (state.successMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.successMessage!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.green,
            ),
          );
          context.read<IndividualDashboardCubit>().clearMessages();
        }
      },
      builder: (context, state) {

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.myRequestsTitle, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () => context.read<IndividualDashboardCubit>().fetchDashboardData(),
              ),
            ],
          ),
          drawer: _buildDrawer(context),
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('create_request_fab'),
            onPressed: () => _showCreateRequestDialog(context),
            backgroundColor: cs.primary,
            icon: const Icon(Icons.add, color: Colors.white),
            label: Text(l10n.requestHelpButton, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          body: switch (state) {
            IndividualDashboardLoading _ => const Center(child: CircularProgressIndicator()),
            IndividualDashboardEmpty _ => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 80, color: cs.onSurface.withValues(alpha: 0.3)),
                  const SizedBox(height: 20),
                  Text(l10n.noRequestsYet, style: GoogleFonts.cairo(fontSize: 18, color: cs.onSurface.withValues(alpha: 0.5))),
                  const SizedBox(height: 12),
                  Text(l10n.clickToCreate, style: GoogleFonts.cairo(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.4))),
                ],
              ),
            ),
            IndividualDashboardLoaded s => RefreshIndicator(
              onRefresh: () async {
                await context.read<IndividualDashboardCubit>().fetchDashboardData();
              },
              child: ListView.builder(
                key: const ValueKey('request_list'),
                padding: const EdgeInsets.all(16),
                itemCount: s.requests.length,
                itemBuilder: (context, index) {
                  final request = s.requests[index];
                  return IndividualRequestCard(
                    request: request,
                    currentUser: widget.user,
                    onCancel: (requestId, status) => _handleCancelRequest(context, requestId, status),
                    onRespondToVolunteer: (requestId, action) {
                      context.read<IndividualDashboardCubit>().respondToVolunteer(requestId, action);
                    },
                    onComplete: (requestId, volunteerId, volunteerName) => _handleCompleteRequest(context, requestId, volunteerId, volunteerName),
                  );
                },
              ),
            ),
            IndividualDashboardError _ => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 80, color: Colors.red),
                  const SizedBox(height: 20),
                  Text("حدث خطأ في تحميل الطلبات", style: GoogleFonts.cairo(fontSize: 18)),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => context.read<IndividualDashboardCubit>().fetchDashboardData(),
                    child: Text("إعادة المحاولة", style: GoogleFonts.cairo()),
                  ),
                ],
              ),
            ),
          },
        );
      },
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: cs.primary),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: cs.primary, size: 40),
            ),
            accountName: Text(widget.user.name, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            accountEmail: null,
          ),
          ListTile(
            leading: Icon(Icons.settings, color: cs.primary),
            title: Text(l10n.settingsLabel, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => locator<ProfileSettingsCubit>(),
                  child: ProfileSettingsScreen(user: widget.user),
                )
              ));
            },
          ),
          const Spacer(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(l10n.logout, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.red)),
            onTap: () async {
              // Use the canonical logout: clears FlutterSecureStorage tokens
              // first (local, instant), then fires server revocation as
              // fire-and-forget — navigation is never blocked by the network.
              await locator<AuthRepository>().logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
