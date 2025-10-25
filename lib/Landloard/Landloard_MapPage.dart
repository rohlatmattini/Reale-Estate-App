
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';

class LandloardMapPage extends StatefulWidget {
  @override
  LandloardMapPage1 createState() => LandloardMapPage1();
}

class LandloardMapPage1 extends State<LandloardMapPage> {
  final LatLng damascusCenter = LatLng(33.5138, 36.2765);
  final MapController _mapController = MapController();
  List<Marker> _markers = [];
  LatLng? _selectedLocation;
  String _selectedAddress = "لم يتم تحديد موقع";
  bool _isLoading = false;


  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _markers.add(
      Marker(
        point: damascusCenter,
        width: 80,
        height: 80,
        child: Icon(Icons.location_pin, color: Colors.red, size: 40),
      ),
    );
  }

  Future<void> _handleTap(LatLng latLng) async {
    setState(() {
      _isLoading = true;
      _selectedLocation = latLng;
      _markers = [
        Marker(
          point: latLng,
          width: 80,
          height: 80,
          child: Icon(Icons.location_pin, color: Colors.blue, size: 40),
        ),
        Marker(
          point: damascusCenter,
          width: 80,
          height: 80,
          child: Icon(Icons.location_pin, color: Colors.red, size: 40),
        ),
      ];
    });

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      ).timeout(Duration(seconds: 10));

      if (placemarks.isEmpty) {
        throw Exception("لا توجد بيانات عنوان لهذا الموقع");
      }

      String address = _formatArabicAddress(placemarks.first);

      setState(() {
        _selectedAddress = address;
        _isLoading = false;
      });

      _showLocationDialog(latLng, address);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _selectedAddress =
        "تعذر جلب العنوان - الإحداثيات: ${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}";
      });

      _showLocationDialog(latLng, _selectedAddress);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("حدث خطأ أثناء جلب العنوان: ${e.toString()}")),
      );
    }
  }

  Future<void> _searchLocation() async {
    String query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      List<Location> locations = await locationFromAddress(query);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        LatLng latLng = LatLng(loc.latitude, loc.longitude);
        _handleTap(latLng);
        _mapController.move(latLng, 15.0);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('لم يتم العثور على الموقع')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل في البحث: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _formatArabicAddress(Placemark placemark) {
    // String street = placemark.street ?? "";
    String subLocality = placemark.subLocality ?? "";
    String locality = placemark.locality ?? "";
    String adminArea = placemark.administrativeArea ?? "";
    String country = placemark.country ?? "";

    List<String> parts = [];

    // if (street.isNotEmpty) parts.add("الشارع: $street");
    if (subLocality.isNotEmpty) parts.add("الحي: $subLocality");
    if (locality.isNotEmpty) parts.add("المدينة: $locality");
    if (adminArea.isNotEmpty) parts.add("المنطقة: $adminArea");
    if (country.isNotEmpty) parts.add("الدولة: $country");

    return parts.isNotEmpty ? parts.join("، ") : "لا يوجد عنوان متاح لهذا الموقع";
  }

  Future<String> _getAddressFromCoordinates(LatLng latLng) async {
    int maxRetries = 3;
    int delaySeconds = 2;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          latLng.latitude,
          latLng.longitude,
        ).timeout(Duration(seconds: delaySeconds * attempt));

        if (placemarks.isEmpty) {
          throw Exception("لا توجد بيانات عنوان لهذا الموقع");
        }

        return _formatArabicAddress(placemarks.first);
      } catch (e) {
        if (attempt == maxRetries) {
          rethrow;
        }
        await Future.delayed(Duration(seconds: delaySeconds * attempt));
      }
    }
    throw Exception("فشل جميع محاولات جلب العنوان");
  }



  void _showLocationDialog(LatLng latLng, address) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("الموقع المحدد"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(address),
            SizedBox(height: 10),
            Text(
              "الإحداثيات: ${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}",
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: Text("إلغاء"),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text("تأكيد"),
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context, {
                'coordinates': latLng,
                'address': address,
              });
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("حدد موقعك على الخريطة"),
        actions: [
          if (_selectedLocation != null)
            IconButton(
              icon: Icon(Icons.check),
              onPressed: () {
                Navigator.pop(context, {
                  'coordinates': _selectedLocation,
                  'address': _selectedAddress,
                });
              },
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: damascusCenter,
              initialZoom: 13.0,
              onTap: (tapPosition, latLng) => _handleTap(latLng),
            ),
            children: [
              TileLayer(
                urlTemplate:
                'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=MTmanIhapnF5Guj9lvvK',
                userAgentPackageName: 'com.example.app',

              ),
              MarkerLayer(markers: _markers),
            ],
          ),

          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'ابحث عن موقع...',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _searchLocation(),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.search),
                    onPressed: _searchLocation,
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.my_location),
        onPressed: () {
          if (_selectedLocation != null) {
            _mapController.move(_selectedLocation!, 15.0);
          } else {
            _mapController.move(damascusCenter, 13.0);
          }
        },
      ),
    );
  }
}