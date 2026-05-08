import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_app/core/services/sanad_assistant_service.dart';
import 'package:mobile_app/shared/models/user_model.dart';

class SanadMapScreen extends StatefulWidget {
  final LatLng? destinationLatLng;
  final String? destinationLabel;
  final UserModel? currentUser; // pass to enable voice request submission

  const SanadMapScreen({
    super.key,
    this.destinationLatLng,
    this.destinationLabel,
    this.currentUser,
  });

  @override
  State<SanadMapScreen> createState() => _SanadMapScreenState();
}

class _SanadMapScreenState extends State<SanadMapScreen> {
  static const LatLng _cairo = LatLng(30.0444, 31.2357);
  GoogleMapController? _mapController;
  Position? _myPosition;
  bool _isAnnouncing = false;
  bool _isRecording  = false;
  final bool _isSubmitting = false;

  int?    _lastRequestId;

  final SanadAssistantService _assistant = SanadAssistantService();

  Set<Marker> get _markers {
    final markers = <Marker>{};
    if (widget.destinationLatLng != null) {
      markers.add(Marker(
        markerId: const MarkerId('destination'),
        position: widget.destinationLatLng!,
        infoWindow: InfoWindow(title: widget.destinationLabel ?? 'موقع الطلب'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ));
    }
    return markers;
  }

  @override
  void initState() {
    super.initState();
    _getMyLocation();
  }

  Future<void> _getMyLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() => _myPosition = pos);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 14),
      );
    } catch (_) {}
  }

  Future<void> _announceDistance() async {
    if (_myPosition == null || widget.destinationLatLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تحديد موقعك أو موقع الطلب', style: GoogleFonts.cairo())),
      );
      return;
    }
    setState(() => _isAnnouncing = true);
    await _assistant.announceDistance(
      originLat: _myPosition!.latitude,
      originLng: _myPosition!.longitude,
      destLat: widget.destinationLatLng!.latitude,
      destLng: widget.destinationLatLng!.longitude,
    );
    if (mounted) setState(() => _isAnnouncing = false);
  }

  /// Record → STT → submit request in one tap
  Future<void> _voiceRequest() async {
    if (_myPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('جاري تحديد موقعك...', style: GoogleFonts.cairo())),
      );
      await _getMyLocation();
      return;
    }

    if (widget.currentUser == null) return;

    setState(() { _isRecording = true; _lastRequestId = null; });

    final requestId = await _assistant.recordAndSubmitRequest(
      userId: widget.currentUser!.id,
      lat: _myPosition!.latitude,
      lng: _myPosition!.longitude,
    );

    if (mounted) {
      setState(() {
        _isRecording   = false;
        _lastRequestId = requestId;
      });
      if (requestId != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text('✅ تم إرسال الطلب #$requestId بنجاح', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _assistant.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIndividual = widget.currentUser?.role == 'needy';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.destinationLabel ?? 'خريطة سند',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(target: _cairo, zoom: 11),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: _markers,
            onMapCreated: (c) => _mapController = c,
          ),

          // Bottom action panel
          Positioned(
            bottom: 20, left: 16, right: 16,
            child: Column(
              children: [
                // Status bubble
                if (_lastRequestId != null)
                  _statusBubble('✅ تم إرسال الطلب رقم #$_lastRequestId', Colors.green),
                if (_isRecording)
                  _statusBubble('🎙️ جاري التسجيل... تحدث الآن', Colors.red),

                const SizedBox(height: 8),

                Row(
                  children: [
                    // Announce distance (volunteer view)
                    if (widget.destinationLatLng != null)
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isAnnouncing ? null : _announceDistance,
                          icon: _isAnnouncing
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.volume_up),
                          label: Text(
                            _isAnnouncing ? 'جاري...' : 'المسافة صوتياً',
                            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),

                    if (widget.destinationLatLng != null) const SizedBox(width: 12),

                    // Voice request button (individual view)
                    if (isIndividual)
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isRecording ? Colors.red : Colors.deepPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isRecording || _isSubmitting ? null : _voiceRequest,
                          icon: _isRecording
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.mic),
                          label: Text(
                            _isRecording ? 'جاري التسجيل...' : 'طلب مساعدة صوتي',
                            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBubble(String text, Color color) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Text(text, style: GoogleFonts.cairo(fontSize: 13, color: color, fontWeight: FontWeight.bold), textDirection: TextDirection.rtl),
  );
}
