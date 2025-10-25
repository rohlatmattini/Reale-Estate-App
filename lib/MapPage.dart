
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';

class MapPage extends StatefulWidget {
  final LatLng? initialLocation;
  final String? cityName;
  final bool isSelectMode;

  const MapPage({
    Key? key,
    this.initialLocation,
    this.cityName,
    this.isSelectMode = false,
  }) : super(key: key);

  @override
  _MapPageState createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final LatLng damascusCenter = LatLng(33.5138, 36.2765);
  final MapController _mapController = MapController();
  List<Marker> _markers = [];
  LatLng? _selectedLocation;
  String _selectedAddress = "Location not available".tr;
  bool _isLoading = false;
  bool _mapReady = false;
  bool _hasInvalidCoordinates = false;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  void _initializeMap() async {
    print('MapPage initialized with:');
    print('- initialLocation: ${widget.initialLocation}');
    print('- cityName: ${widget.cityName}');
    print('- isSelectMode: ${widget.isSelectMode}');

    // التحقق من الإحداثيات الصفرية
    if (widget.initialLocation != null &&
        widget.initialLocation!.latitude == 0.0 &&
        widget.initialLocation!.longitude == 0.0) {

      print('Invalid coordinates (0.0, 0.0) detected');
      _hasInvalidCoordinates = true;

      if (widget.cityName != null && widget.cityName!.isNotEmpty) {
        setState(() => _isLoading = true);
        await _getCoordinatesFromCity(widget.cityName!);
      } else {
        _setLocation(damascusCenter);
        _selectedAddress = "Default location (Invalid coordinates)".tr;
      }

    } else if (widget.initialLocation != null) {

      _setLocation(widget.initialLocation!);
      _getAddressFromCoordinates(widget.initialLocation!);

    } else if (widget.cityName != null && widget.cityName!.isNotEmpty) {

      setState(() => _isLoading = true);
      await _getCoordinatesFromCity(widget.cityName!);

    } else {

      _setLocation(damascusCenter);
      _selectedAddress = "Default location (Damascus)".tr;

    }
  }

  void _setLocation(LatLng location) {
    setState(() {
      _selectedLocation = location;
      _markers = [
        Marker(
          point: location,
          width: 60,
          height: 60,
          child: Icon(Icons.location_pin, color: Colors.red, size: 40),
        ),
      ];
    });
  }

  Future<void> _getCoordinatesFromCity(String cityName) async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Location> locations = await locationFromAddress(cityName);
      if (locations.isNotEmpty) {
        final location = locations.first;
        _selectedLocation = LatLng(location.latitude, location.longitude);

        setState(() {
          _markers.add(
            Marker(
              point: _selectedLocation!,
              width: 80,
              height: 80,
              child: Icon(Icons.location_pin, color: Colors.blue, size: 40),
            ),
          );
        });

        _getAddressFromCoordinates(_selectedLocation!);
        _mapController.move(_selectedLocation!, 15.0);
      }
    } catch (e) {
      setState(() {
        _selectedAddress = "Failed to get location".tr;
        _isLoading = false;
      });
    }
  }

  Future<void> _getAddressFromCoordinates(LatLng latLng) async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      ).timeout(Duration(seconds: 10));

      if (placemarks.isNotEmpty) {
        setState(() {
          _selectedAddress = _formatAddress(placemarks.first);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _selectedAddress = "Failed to get address".tr;
        _isLoading = false;
      });
    }
  }

  String _formatAddress(Placemark placemark) {
    List<String> parts = [];

    if (placemark.street?.isNotEmpty ?? false) {
      parts.add("${placemark.street}");
    }
    if (placemark.subLocality?.isNotEmpty ?? false) {
      parts.add("${placemark.subLocality}");
    }
    if (placemark.locality?.isNotEmpty ?? false) {
      parts.add("${placemark.locality}");
    }
    if (placemark.administrativeArea?.isNotEmpty ?? false) {
      parts.add("${placemark.administrativeArea}");
    }
    if (placemark.country?.isNotEmpty ?? false) {
      parts.add("${placemark.country}");
    }

    return parts.isNotEmpty ? parts.join(", ") : "Address not available".tr;
  }

  // هذه الدوال للوضع الاختياري فقط (للمالك)
  Future<void> _handleTap(LatLng latLng) async {
    if (!widget.isSelectMode) return;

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
      ];
    });

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      ).timeout(Duration(seconds: 10));

      if (placemarks.isNotEmpty) {
        setState(() {
          _selectedAddress = _formatAddress(placemarks.first);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _selectedAddress = "Failed to get address".tr;
        _isLoading = false;
      });
    }
  }

  Future<void> _searchLocation() async {
    if (!widget.isSelectMode) return;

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
          SnackBar(content: Text('Location not found'.tr)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search failed: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isSelectMode ? "Select location".tr : "Item location".tr),
        actions: [
          if (widget.isSelectMode && _selectedLocation != null)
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
              initialCenter: widget.initialLocation ?? damascusCenter,
              initialZoom: 15.0,
              onTap: widget.isSelectMode
                  ? (tapPosition, latLng) => _handleTap(latLng)
                  : null,
              onMapReady: () {
                if (widget.initialLocation != null) {
                  _mapController.move(widget.initialLocation!, 15.0);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=MTmanIhapnF5Guj9lvvK',
                userAgentPackageName: 'com.example.app',

              ),
              MarkerLayer(markers: _markers),
            ],
          ),

          if (widget.isSelectMode)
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
                          hintText: 'Search for location...'.tr,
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

          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Card(
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Location:".tr,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 5),
                    Text(_selectedAddress),
                    if (_selectedLocation != null)
                      Text(
                        "Coordinates: ${_selectedLocation!.latitude.toStringAsFixed(6)}, ${_selectedLocation!.longitude.toStringAsFixed(6)}",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                  ],
                ),
              ),
            ),
          ),

          if (_isLoading)
            Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),

      floatingActionButton: widget.isSelectMode
          ? FloatingActionButton(
        child: Icon(Icons.my_location),
        onPressed: () {
          if (_selectedLocation != null) {
            _mapController.move(_selectedLocation!, 15.0);
          } else {
            _mapController.move(damascusCenter, 13.0);
          }
        },
      )
          : null,
    );
  }
}