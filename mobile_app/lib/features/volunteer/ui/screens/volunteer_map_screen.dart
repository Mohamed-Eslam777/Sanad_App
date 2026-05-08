import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/location_service.dart';
import 'package:mobile_app/core/services/map_command_listener.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_map_cubit.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_map_state.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:url_launcher/url_launcher.dart';

class VolunteerMapScreen extends StatefulWidget {
  final UserModel volunteer;
  const VolunteerMapScreen({super.key, required this.volunteer});

  @override
  State<VolunteerMapScreen> createState() => _VolunteerMapScreenState();
}

class _VolunteerMapScreenState extends State<VolunteerMapScreen> {
  GoogleMapController? _mapController;
  static const LatLng _cairo = LatLng(30.0444, 31.2357);
  Position? _myPosition;

  bool _isAnnouncing = false;

  final SanadAssistantService _assistant = SanadAssistantService();
  final MapCommandListener _cmdListener = MapCommandListener();
  bool _commandModeActive = false;
  StreamSubscription<Position>? _locationSub;

  static const _pendingHue = BitmapDescriptor.hueRed;
  static const _acceptedHue = BitmapDescriptor.hueOrange;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _cmdListener.onListeningChanged = (listening) {
      if (mounted) setState(() => _commandModeActive = listening);
    };
    _cmdListener.onCommand = (cmd) {
      if (!mounted) return;
      if (cmd.intent == MapIntent.createRequest) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('جاري فتح شاشة الطلب...', style: GoogleFonts.cairo()), backgroundColor: Colors.green),
        );
      }
    };

    await _fetchMyLocation();
    _startLiveTracking();
  }

  Future<void> _fetchMyLocation() async {
    final pos = await LocationService()
        .getCurrentLocationWithDialog(context)
        .catchError((_) => null);
    if (pos != null && mounted) {
      setState(() => _myPosition = pos);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 13),
      );
    }
  }

  void _startLiveTracking() {
    _locationSub = LocationService().startLiveTracking().listen((pos) {
      if (mounted) setState(() => _myPosition = pos);
    });
  }

  Set<Marker> _buildMarkers(List<HelpRequestModel> requests) {
    final Set<Marker> markers = {};
    for (final req in requests) {
      if (!req.hasCoordinates) continue;
      markers.add(
        Marker(
          markerId: MarkerId('req_${req.id}'),
          position: LatLng(req.latitude!, req.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            req.status == 'pending' ? _pendingHue : _acceptedHue,
          ),
          infoWindow: InfoWindow(
            title: req.individual?.name ?? 'طلب #${req.id}',
            snippet: req.requestType,
          ),
          onTap: () => _showRequestBottomSheet(req),
        ),
      );
    }

    if (_myPosition != null) {
      markers.add(Marker(
        markerId: const MarkerId('my_location'),
        position: LatLng(_myPosition!.latitude, _myPosition!.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'موقعك الحالي'),
      ));
    }
    return markers;
  }

  Future<void> _announceDistance(HelpRequestModel req) async {
    if (_myPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('جاري تحديد موقعك...', style: GoogleFonts.cairo())),
      );
      return;
    }
    if (mounted) setState(() => _isAnnouncing = true);
    await _assistant.announceDistance(
      originLat: _myPosition!.latitude,
      originLng: _myPosition!.longitude,
      destLat: req.latitude!,
      destLng: req.longitude!,
    );
    if (mounted) setState(() => _isAnnouncing = false);
  }

  Future<void> _navigate(HelpRequestModel req) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${req.latitude},${req.longitude}'
      '&travelmode=driving',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${req.latitude}, ${req.longitude}', style: GoogleFonts.cairo())),
      );
    }
  }

  void _showNewRequestSnackbar(HelpRequestModel req) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red[700],
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            const Icon(Icons.notification_important, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '🆕 طلب جديد: ${req.requestType} — ${req.individual?.name ?? ''}',
                style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'عرض',
          textColor: Colors.yellow,
          onPressed: () => _showRequestBottomSheet(req),
        ),
      ),
    );
  }

  void _showRequestBottomSheet(HelpRequestModel req) {
    final cs = Theme.of(context).colorScheme;

    double? distKm;
    String? eta;
    if (_myPosition != null && req.hasCoordinates) {
      distKm = LocationService.calculateDistance(
        _myPosition!.latitude, _myPosition!.longitude,
        req.latitude!, req.longitude!,
      );
      eta = LocationService.estimateETA(distKm);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: cs.primary.withValues(alpha: 0.1),
                    backgroundImage: req.individual?.selfiePath != null
                        ? NetworkImage(ApiConstants.getUploadedFileUrl(req.individual!.selfiePath!))
                        : null,
                    child: req.individual?.selfiePath == null
                        ? Icon(Icons.person, color: cs.primary, size: 28)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req.individual?.name ?? 'طلب #${req.id}',
                          style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          req.requestType,
                          style: GoogleFonts.cairo(fontSize: 13, color: cs.primary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: req.status == 'pending' ? Colors.red.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      req.status == 'pending' ? 'معلّق' : 'مقبول',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: req.status == 'pending' ? Colors.red : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(req.description, style: GoogleFonts.cairo(fontSize: 14, height: 1.5)),
              if (distKm != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.directions_walk, color: cs.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '${distKm.toStringAsFixed(1)} كم',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: cs.primary),
                      ),
                      const SizedBox(width: 16),
                      const Icon(Icons.access_time, color: Colors.orange, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'الوصول: $eta',
                        style: GoogleFonts.cairo(color: Colors.orange[800], fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isAnnouncing
                          ? null
                          : () async {
                              Navigator.pop(context);
                              await _announceDistance(req);
                            },
                      icon: const Icon(Icons.volume_up, size: 20),
                      label: Text('إعلان صوتي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _navigate(req);
                      },
                      icon: const Icon(Icons.navigation, size: 20),
                      label: Text('التنقل', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cmdListener.stop();
    _locationSub?.cancel();
    _mapController?.dispose();
    _assistant.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return BlocConsumer<VolunteerMapCubit, VolunteerMapState>(
      listener: (context, state) {
        if (state.newRequest != null) {
          _showNewRequestSnackbar(state.newRequest!);
          context.read<VolunteerMapCubit>().clearMessages();
        }
      },
      builder: (context, state) {
        final isLoading = state.status == VolunteerMapStatus.loading;
        final markers = _buildMarkers(state.requests);

        return Scaffold(
          appBar: AppBar(
            title: Text('خريطة الطلبات', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
            actions: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(left: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green, // Assuming connected since WebSocketService manages it internally
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi, color: Colors.white, size: 13),
                      const SizedBox(width: 4),
                      Text(
                        'مباشر',
                        style: GoogleFonts.cairo(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () => context.read<VolunteerMapCubit>().fetchActiveRequests(),
              ),
              IconButton(
                tooltip: _cmdListener.isActive ? 'إيقاف الأوامر الصوتية' : 'تشغيل الأوامر الصوتية',
                icon: Icon(
                  _cmdListener.isActive ? Icons.mic : Icons.mic_none,
                  color: _commandModeActive ? Colors.greenAccent : Colors.white,
                ),
                onPressed: () {
                  if (_cmdListener.isActive) {
                    _cmdListener.stop();
                    if (mounted) setState(() {});
                  } else {
                    _cmdListener.startListening();
                    if (mounted) setState(() {});
                  }
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _myPosition != null
                      ? LatLng(_myPosition!.latitude, _myPosition!.longitude)
                      : _cairo,
                  zoom: 13,
                ),
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                markers: markers,
                onMapCreated: (c) {
                  _mapController = c;
                  if (_myPosition != null) {
                    c.animateCamera(CameraUpdate.newLatLngZoom(
                      LatLng(_myPosition!.latitude, _myPosition!.longitude), 13,
                    ));
                  }
                },
              ),
              if (isLoading)
                Container(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
              if (state.errorMessage != null)
                Positioned(
                  top: 12, left: 16, right: 16,
                  child: Material(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.red[700],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(state.errorMessage!, style: GoogleFonts.cairo(color: Colors.white)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
                            onPressed: () => context.read<VolunteerMapCubit>().fetchActiveRequests(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 20, left: 16,
                child: FloatingActionButton.extended(
                  heroTag: 'count',
                  backgroundColor: cs.primary,
                  onPressed: () => context.read<VolunteerMapCubit>().fetchActiveRequests(),
                  icon: const Icon(Icons.list_alt, color: Colors.white),
                  label: Text(
                    '${state.requests.length} طلب',
                    style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
