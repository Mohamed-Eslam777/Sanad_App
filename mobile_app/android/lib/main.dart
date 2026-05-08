import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart'; // المكتبة الجديدة

void main() => runApp(const MaterialApp(home: RequestPage(), debugShowCheckedModeBanner: false));

class RequestPage extends StatefulWidget {
  const RequestPage({super.key});
  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  String _locationStatus = "لم يتم تحديد موقع بعد";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سند - طلب مساعدة'), backgroundColor: Colors.red[900], foregroundColor: Colors.white),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: () async {
                final LatLng? result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FullScreenMap()),
                );
                if (result != null) {
                  setState(() {
                    _locationStatus = "تم تحديد الموقع ✅ (${result.latitude.toStringAsFixed(4)}, ${result.longitude.toStringAsFixed(4)})";
                  });
                }
              },
              icon: const Icon(Icons.map),
              label: const Text("حدد مكانك من الخريطة"),
            ),
            const SizedBox(height: 20),
            Text(_locationStatus),
          ],
        ),
      ),
    );
  }
}

class FullScreenMap extends StatefulWidget {
  const FullScreenMap({super.key});
  @override
  State<FullScreenMap> createState() => _FullScreenMapState();
}

class _FullScreenMapState extends State<FullScreenMap> {
  GoogleMapController? _mapController;

  // دالة ذكية بتروح لموقعك فوراً
  Future<void> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    // جلب الإحداثيات الحالية
    Position position = await Geolocator.getCurrentPosition();
    
    // تحريك الكاميرا لموقع التليفون
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(position.latitude, position.longitude), 15),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اضغط لتحديد الموقع')),
      body: GoogleMap(
        initialCameraPosition: const CameraPosition(target: LatLng(30.04, 31.23), zoom: 10),
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        onMapCreated: (controller) {
          _mapController = controller;
          _determinePosition(); // أول ما الخريطة تفتح، طيران على مكانك!
        },
        onTap: (pos) => Navigator.pop(context, pos),
      ),
    );
  }
}