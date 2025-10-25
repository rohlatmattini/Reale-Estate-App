import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:real_estate/Landloard/LandLord_Drawer.dart';
import 'package:real_estate/Landloard/Properties_Details.dart';
import '../Theme/ThemeController.dart';
import '../Token.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import '../login.dart';
import 'Cars_Details.dart';
import 'Lists_Landloard/createCar.dart';
import 'Lists_Landloard/createPropert.dart';

class Landlord_Homepage extends StatefulWidget {
  @override
  State<Landlord_Homepage> createState() => Landlord_Homepage1();
}

class Landlord_Homepage1 extends State<Landlord_Homepage> {
  final ThemeController themeController = Get.find();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final RefreshController _refreshController = RefreshController(initialRefresh: false);
  List<VehicleOwner> vehicles = [];
  List<PropertyOwner> properties = [];
  bool isLoading = true;
  String errorMessage = '';
  bool isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _checkLoginStatus() async {
    final token = await Token.getToken();
    if (token != null) {
      setState(() {
        isLoggedIn = true;
      });
      _fetchData();
    } else {
      Get.offAll(() => Login());
    }
  }

  void _onSearchChanged() {
    setState(() {});
  }

  List<PropertyOwner> get _filteredProperties {
    if (_searchController.text.isEmpty) {
      return properties;
    }
    final searchTerm = _searchController.text.toLowerCase();
    return properties.where((property) {
      return property.title.toLowerCase().contains(searchTerm) ||
          property.city.toLowerCase().contains(searchTerm) ||
          typeValues.reverse[property.type]!.toLowerCase().contains(searchTerm) ||
          property.address.toString().contains(searchTerm) ||
          property.price.toString().contains(searchTerm) ||
          property.description.toLowerCase().contains(searchTerm);
    }).toList();
  }

  List<VehicleOwner> get _filteredVehicles {
    if (_searchController.text.isEmpty) {
      return vehicles;
    }
    final searchTerm = _searchController.text.toLowerCase();
    return vehicles.where((vehicle) {
      return vehicle.brand.toLowerCase().contains(searchTerm) ||
          vehicle.model.toLowerCase().contains(searchTerm) ||
          vehicle.city.toLowerCase().contains(searchTerm) ||
          vehicle.year.toString().contains(searchTerm) ||
          vehicle.price.toString().contains(searchTerm);
    }).toList();
  }

  Future<void> _fetchData() async {
    if (!isLoggedIn) return;

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      await Future.wait([
        _fetchProperties(),
        _fetchVehicle(),
      ]);
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Error loading data: ${e.toString()}';
      });
    }
  }

  Future<void> _onRefresh() async {
    try {
      await Future.wait([
        _fetchProperties(),
        _fetchVehicle(),
      ]);
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      setState(() {
        errorMessage = 'Error refreshing data: ${e.toString()}';
      });
    }
  }

  Future<void> _fetchProperties() async {
    try {
      final token = await Token.getToken();
      if (token == null) return;

      var headers = {
        'Authorization': 'Bearer $token',
      };
      var request = http.Request(
          'GET', Uri.parse('${Token.baseUrl1}/api/owner/properties/index'));

      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(responseBody);
        setState(() {
          properties = data.map((item) => PropertyOwner.fromJson(item)).toList();
        });
      } else if (response.statusCode == 401) {
        print(responseBody);
        await Token.clearToken();
        Get.offAll(() => Login());
      } else {
        throw Exception('Failed to load properties: ${response.reasonPhrase}');
      }
    } catch (e) {
      throw Exception('Properties error: ${e.toString()}');
    }
  }

  Future<void> _fetchVehicle() async {
    try {
      final token = await Token.getToken();
      if (token == null) return;

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token'
      };
      var request = http.Request(
          'GET', Uri.parse('${Token.baseUrl1}/api/owner/vehicles/index'));

      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(responseBody);
        setState(() {
          vehicles = data.map((item) => VehicleOwner.fromJson(item)).toList();
        });
      } else if (response.statusCode == 401) {
        await Token.clearToken();
        Get.offAll(() => Login());
      } else {
        throw Exception('Failed to load vehicles: ${response.reasonPhrase}');
      }
    } catch (e) {
      throw Exception('Vehicles error: ${e.toString()}');
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {});
  }

  Future<String> _getFullImageUrl(String imagePath) async {
    final token = await Token.getToken();
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    imagePath = imagePath.replaceAll('storage/', '').replaceAll('storage\\', '');
    imagePath = imagePath.replaceAll(RegExp(r'^/'), '');

    return '${Token.baseUrl1}/storage/$imagePath?token=$token';
  }

  @override
  Widget build(BuildContext context) {
    if (!isLoggedIn) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return  WillPopScope( // ← أضف هنا
        onWillPop: () async {
      final shouldExit = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('تأكيد الخروج'.tr),
          content: Text('هل تريد الخروج من التطبيق؟'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('إلغاء'.tr),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('خروج'.tr),
            ),
          ],
        ),
      );
      return shouldExit ?? false;
    },
    child: DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: LandlordDrawer(),
        appBar: AppBar(
          title: Text('My Advertisements'.tr),
          bottom: TabBar(
            indicatorColor: Colors.deepOrangeAccent, // أضف هذا السطر
            labelColor: Colors.deepOrangeAccent,
            tabs: [
              Tab(text: 'العقارات'),
              Tab(text: 'السيارات'),
            ],
          ),
        ),
        body: SmartRefresher(
          controller: _refreshController,
          onRefresh: _onRefresh,
          child: Column(
              children: [
          Padding(
          padding: const EdgeInsets.all(10.0),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                icon: Icon(Icons.clear),
                onPressed: _clearSearch,
              )
                  : null,
              hintText: 'Search...'.tr,
              hintStyle: TextStyle(color: themeController.isDarkMode.value
                  ? Colors.white
                  : Colors.black,),
              filled: true,
              fillColor:  themeController.isDarkMode.value
                  ? Colors.grey[800]
                  : Colors.grey[200],
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black54),
                borderRadius: BorderRadius.all(Radius.circular(35.0))),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.orange),
                  borderRadius: BorderRadius.all(Radius.circular(35.0)),
                ),
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              children: [
                _buildPropertiesTab(),
                _buildVehiclesTab(),
              ],
            ),
          ),
          ],
        ),
      ),
    ),
    ));
  }

  Widget _buildPropertiesTab() {
    if (isLoading && properties.isEmpty) {
      return Center(child: CircularProgressIndicator());
    } else if (errorMessage.isNotEmpty) {
      return Center(child: Text(errorMessage));
    } else if (properties.isEmpty) {
      return Center(child: Text('No properties found'));
    } else {
      return GridView.builder(
        padding: EdgeInsets.all(10),
        physics: AlwaysScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 3 / 4,
        ),
        itemCount: _filteredProperties.length,
        itemBuilder: (context, index) {
          final property = _filteredProperties[index];
          return InkWell(
            onTap: (){
              Navigator.of(context).push(MaterialPageRoute(builder: (context)=>Owner_DetailsProperty(property.id)));
              },
            child: Card(
              color: themeController.isDarkMode.value
                  ? Colors.blueGrey[800]
                  : Colors.white70,
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                      child: property.images.isNotEmpty
                          ? FutureBuilder<String>(
                        future: _getFullImageUrl(property.images.first),
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return CachedNetworkImage (
                              imageUrl: snapshot.data!,
                              httpHeaders: {
                            "Authorization": "Bearer ${ Token.getToken()}",
                            "Accept": "application/json"
                            },
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[300],
                                child: Center(child: CircularProgressIndicator()),
                              ),
                              errorWidget: (context, url, error) => Icon(Icons.error),
                            );
                          }
                          return Container(
                            color: Colors.grey[300],
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                      )
                          : Center(
                        child: Icon(Icons.home, size: 60, color: Colors.grey),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            typeValues.reverse[property.type]!,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            property.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12),
                          ),
                          Spacer(),
                          Text(
                            '${property.price} \$',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrangeAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }

  Widget _buildVehiclesTab() {
    if (isLoading && vehicles.isEmpty) {
      return Center(child: CircularProgressIndicator());
    } else if (errorMessage.isNotEmpty) {
      return Center(child: Text(errorMessage));
    } else if (vehicles.isEmpty) {
      return Center(child: Text('No vehicles found'));
    } else {
      return GridView.builder(
        padding: EdgeInsets.all(10),
        physics: AlwaysScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 3 / 4,
        ),
        itemCount: _filteredVehicles.length,
        itemBuilder: (context, index) {
          final vehicle = _filteredVehicles[index];
          return InkWell(
            onTap: (){
              Navigator.of(context).push(MaterialPageRoute(builder: (context)=>Owner_DetailsCar(vehicle.id)));
            },
            child: Card(
              color: themeController.isDarkMode.value
                  ? Colors.blueGrey[800]
                  : Colors.white70,
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                      child: vehicle.images.isNotEmpty
                          ? FutureBuilder<String>(
                        future: _getFullImageUrl(vehicle.images.first),
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return CachedNetworkImage(
                              imageUrl: snapshot.data!,
                              httpHeaders: {
                                "Authorization": "Bearer ${Token.getToken()}",
                                "Accept": "application/json"
                              },
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[300],
                                child: Center(child: CircularProgressIndicator()),
                              ),
                              errorWidget: (context, url, error) => Icon(Icons.error),
                            );
                          }
                          return Container(
                            color: Colors.grey[300],
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                      )
                          : Center(
                        child: Icon(Icons.directions_car, size: 60, color: Colors.grey),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${vehicle.brand} ${vehicle.model}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Year: ${vehicle.year}',
                            style: TextStyle(fontSize: 12),
                          ),
                          Spacer(),
                          Text(
                            '${vehicle.price} \$',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrangeAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }
}