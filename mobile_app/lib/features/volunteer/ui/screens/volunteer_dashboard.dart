import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/services/location_service.dart';
import 'package:mobile_app/core/services/notification_service.dart';
import 'package:mobile_app/core/utils/accessibility_mixin.dart';
import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/profile/ui/screens/profile_settings_screen.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_cubit.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_cubit.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_state.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_map_cubit.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_map_screen.dart';
import 'package:mobile_app/features/volunteer/ui/widgets/help_request_card.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:mobile_app/shared/widgets/voice_toggle_button.dart';
import 'package:mobile_app/shared/widgets/volunteer_stats_card.dart';

class VolunteerDashboard extends StatefulWidget {
  final UserModel user;
  const VolunteerDashboard({super.key, required this.user});

  @override
  State<VolunteerDashboard> createState() => _VolunteerDashboardState();
}

class _VolunteerDashboardState extends State<VolunteerDashboard> with AccessibilityMixin {
  @override
  String get screenAnnouncement =>
      'لوحة تحكم المتطوع. يمكنك رؤية طلبات المساعدة المتاحة والرد عليها.';

  final NotificationService _notificationService = NotificationService();
  final LocationService _locationService = LocationService();
  Position? _myPosition;
  StreamSubscription<Position>? _locationSub;

  String _searchQuery = '';
  String _selectedType = 'الكل';
  final List<String> _requestTypes = ['الكل', 'MEDICAL', 'TRANSPORTATION', 'ACCOMPANIMENT', 'OTHER'];

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    final locationFuture = _locationService.getCurrentLocationWithDialog(context);
    await _notificationService.initialize();

    locationFuture.then((pos) {
      if (pos != null && mounted) setState(() => _myPosition = pos);
    });

    _locationSub = _locationService.startLiveTracking().listen((pos) {
      if (mounted) setState(() => _myPosition = pos);
    });
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return BlocConsumer<VolunteerDashboardCubit, VolunteerDashboardState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!, style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
            ),
          );
          context.read<VolunteerDashboardCubit>().clearMessages();
        }
        if (state.successMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.successMessage!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.green,
            ),
          );
          context.read<VolunteerDashboardCubit>().clearMessages();
        }
      },
      builder: (context, state) {
        final double? averageRating = switch (state) {
          VolunteerDashboardLoaded s => s.averageRating,
          VolunteerDashboardEmpty s => s.averageRating,
          _ => null,
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.helpRequestsTitle, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
            actions: [
              if (averageRating != null)
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.white, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          averageRating.toStringAsFixed(1),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const VoiceToggleButton(),
              IconButton(
                icon: const Icon(Icons.map_outlined, color: Colors.white),
                tooltip: 'خريطة الطلبات',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BlocProvider(
                      create: (_) => VolunteerMapCubit(
                        repository: locator<VolunteerRepository>(),
                        wsService: WebSocketService(),
                        currentUser: widget.user,
                      ),
                      child: VolunteerMapScreen(volunteer: widget.user),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () {
                  context.read<VolunteerDashboardCubit>().fetchDashboardData();
                },
              ),
            ],
          ),
          drawer: _buildDrawer(context),
          body: Column(
            children: [
              // Volunteer Stats Card at the top
              IntrinsicHeight(
                child: VolunteerStatsCard(volunteerId: widget.user.id),
              ),
              
              // Existing requests list
              Expanded(
                child: switch (state) {
                  VolunteerDashboardLoading _ => const Center(child: CircularProgressIndicator()),
                  VolunteerDashboardEmpty _ => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined, size: 80, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                        const SizedBox(height: 20),
                        Text(
                          "لا توجد طلبات مساعدة حالياً",
                          style: GoogleFonts.cairo(fontSize: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                        ),
                      ],
                    ),
                  ),
                  VolunteerDashboardLoaded s => Builder(
                    builder: (context) {
                      final filteredRequests = s.requests.where((req) {
                        final matchesSearch = _searchQuery.isEmpty ||
                            (req.description.toLowerCase().contains(_searchQuery.toLowerCase())) ||
                            (req.location.toLowerCase().contains(_searchQuery.toLowerCase()));
                        final matchesType = _selectedType == 'الكل' || req.requestType == _selectedType;
                        return matchesSearch && matchesType;
                      }).toList();

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: Column(
                              children: [
                                TextField(
                                  key: const ValueKey('search_field'),
                                  decoration: InputDecoration(
                                    hintText: 'ابحث في الطلبات...',
                                    prefixIcon: const Icon(Icons.search),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                                  ),
                                  onChanged: (val) {
                                    setState(() {
                                      _searchQuery = val;
                                    });
                                  },
                                ),
                                const SizedBox(height: 8),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: _requestTypes.map((type) {
                                      return Padding(
                                        padding: const EdgeInsets.only(left: 8.0),
                                        child: ChoiceChip(
                                          label: Text(type),
                                          selected: _selectedType == type,
                                          onSelected: (selected) {
                                            if (selected) {
                                              setState(() {
                                                _selectedType = type;
                                              });
                                            }
                                          },
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: () async {
                                await context.read<VolunteerDashboardCubit>().fetchDashboardData();
                              },
                              child: ListView.builder(
                                key: const ValueKey('request_list'),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: filteredRequests.length,
                                itemBuilder: (context, index) {
                                  final request = filteredRequests[index];
                                  double? distanceKm;
                                  String? eta;
                                  if (_myPosition != null && request.hasCoordinates) {
                                    distanceKm = LocationService.calculateDistance(
                                      _myPosition!.latitude, _myPosition!.longitude,
                                      request.latitude!, request.longitude!,
                                    );
                                    eta = LocationService.estimateETA(distanceKm);
                                  }
                                  return HelpRequestCard(
                                    request: request,
                                    currentUser: widget.user,
                                    distanceKm: distanceKm,
                                    eta: eta,
                                    onAccept: (reqId) {
                                      context.read<VolunteerDashboardCubit>().acceptRequest(reqId);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  VolunteerDashboardError _ => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 80, color: Colors.red),
                        const SizedBox(height: 20),
                        Text(
                          "حدث خطأ في تحميل الطلبات",
                          style: GoogleFonts.cairo(fontSize: 18),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => context.read<VolunteerDashboardCubit>().fetchDashboardData(),
                          child: Text("إعادة المحاولة", style: GoogleFonts.cairo()),
                        ),
                      ],
                    ),
                  ),
                },
              ),
            ],
          ),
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
