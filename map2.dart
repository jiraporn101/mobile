import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class GoogleMapScreen2 extends StatefulWidget {
  const GoogleMapScreen2({super.key});

  @override
  State<GoogleMapScreen2> createState() => _GoogleMapScreen2State();
}

class _GoogleMapScreen2State extends State<GoogleMapScreen2> {
  GoogleMapController? _controller;

  LatLng? _currentLatLng;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    var status = await Permission.location.request();
    if (!status.isGranted) return;

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    _currentLatLng = LatLng(position.latitude, position.longitude);

    _markers.add(
      Marker(
        markerId: const MarkerId("current_location"),
        position: _currentLatLng!,
        infoWindow: const InfoWindow(title: "ตำแหน่งของฉัน"),
      ),
    );

    setState(() {});

    _controller?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: _currentLatLng!,
          zoom: 16,
        ),
      ),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _controller = controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ตำแหน่งปัจจุบันของฉัน"),
      ),
      body: GoogleMap(
        onMapCreated: _onMapCreated,
        initialCameraPosition: const CameraPosition(
          target: LatLng(13.7563, 100.5018),
          zoom: 14,
        ),
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        markers: _markers,
      ),
    );
  }
}
