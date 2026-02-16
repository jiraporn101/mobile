import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';

// สำหรับแก้ปัญหา SSL Certificate ใน Emulator
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

class GoogleMapFromDB extends StatefulWidget {
  const GoogleMapFromDB({super.key});

  @override
  State<GoogleMapFromDB> createState() => _GoogleMapFromDBState();
}

class _GoogleMapFromDBState extends State<GoogleMapFromDB> {
  GoogleMapController? _controller;
  Set<Marker> _markers = {};
  LatLng _currentPosition = const LatLng(13.7563, 100.5018); // กรุงเทพฯ
  bool _isLoading = true;
  
  // ตัวควบคุมช่องกรอกชื่อสถานที่
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    HttpOverrides.global = MyHttpOverrides(); // เปิดใช้งานการข้าม SSL
    _getCurrentLocation();
    _fetchLocations();
  }

  // 1. ดึงพิกัดปัจจุบัน (Workshop #9.3)
  Future<void> _getCurrentLocation() async {
    var status = await Permission.location.request();
    if (status.isGranted) {
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });

      _controller?.animateCamera(CameraUpdate.newCameraPosition(
        CameraPosition(target: _currentPosition, zoom: 15.0),
      ));
    } else {
      setState(() => _isLoading = false);
    }
  }

  // 2. ดึงข้อมูลหมุดทั้งหมดจาก MySQL
  Future<void> _fetchLocations() async {
    // เปลี่ยน URL เป็นไอพีเครื่องคุณถ้าใช้ localhost (เช่น http://10.0.2.2/...)
    final url = Uri.parse("https://hosting.udru.ac.th/~it67040233101/location_project/get_location.php");
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        Set<Marker> tempMarkers = {};

        for (var item in data) {
          tempMarkers.add(
            Marker(
              markerId: MarkerId(item["id"].toString()),
              position: LatLng(
                double.parse(item["latitude"].toString()),
                double.parse(item["longitude"].toString()),
              ),
              infoWindow: InfoWindow(title: item["name"]),
            ),
          );
        }
        setState(() => _markers = tempMarkers);
      }
    } catch (e) {
      print("Error fetching: $e");
    }
  }

  // 3. ฟังก์ชันส่งข้อมูลไปบันทึกใน MySQL (Workshop #9.4)
  Future<void> _saveLocation() async {
    if (_nameController.text.isEmpty) return;

    final url = Uri.parse("https://hosting.udru.ac.th/~it67040233101/location_project/save_location.php");

    try {
      final response = await http.post(url, body: {
        "name": _nameController.text,
        "latitude": _currentPosition.latitude.toString(),
        "longitude": _currentPosition.longitude.toString(),
      });

      if (response.statusCode == 200) {
        _nameController.clear();
        _fetchLocations(); // โหลดหมุดใหม่ทันที
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("บันทึกพิกัดสำเร็จ!")),
        );
      }
    } catch (e) {
      print("Error saving: $e");
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _controller = controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Google Map"),
        actions: [
          IconButton(onPressed: _fetchLocations, icon: const Icon(Icons.refresh))
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              onMapCreated: _onMapCreated,
              initialCameraPosition: CameraPosition(target: _currentPosition, zoom: 15),
              markers: _markers,
              myLocationEnabled: true,
            ),
    );
  }
}