import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Fvourite/DataController.dart';
import 'package:real_estate/Lists/Car.dart';
import 'package:real_estate/Lists/Property.dart';
import 'package:real_estate/realestateScreen/Details_RealeEstate.dart';
import '../Token.dart';
import '../carScreen/DetailCars.dart';
import 'favourit_Manager.dart';

class FavouriteItem {
  int id;
  String itemType;
  int itemId;

  FavouriteItem({
    required this.id,
    required this.itemType,
    required this.itemId,
  });

  factory FavouriteItem.fromJson(Map<String, dynamic> json) {
    return FavouriteItem(
      id: json["id"] ?? 0,
      itemType: json["item_type"] ?? "",
      itemId: json["item_id"] ?? 0,
    );
  }
}

class FavouriteScreen extends StatefulWidget {
  @override
  _FavouriteScreenState createState() => _FavouriteScreenState();
}

class _FavouriteScreenState extends State<FavouriteScreen>
    with SingleTickerProviderStateMixin {
  final DataController dataController = Get.find();
  late TabController _tabController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFavourites();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFavourites() async {
    setState(() => _isLoading = true);
    await myFavorite();
    setState(() => _isLoading = false);
  }

  Future<void> myFavorite() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        Get.snackbar('Error'.tr, 'Please login first'.tr);
        return;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

      final response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/myfavorit'),
        headers: headers,
      );

      print('Favorites response status: ${response.statusCode}');
      print('Favorites response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final List<dynamic> favoritesList = responseData is List
            ? responseData
            : responseData['data'] ?? [];

        print('Number of favorites: ${favoritesList.length}');

        final List<FavouriteItem> favouriteItems = favoritesList
            .map((item) => FavouriteItem.fromJson(item))
            .toList();

        await _loadFavouriteDetails(favouriteItems);
      } else {
        print('Failed to load favorites: ${response.statusCode}');
        Get.snackbar('Error'.tr, 'Failed to load favorites'.tr);
      }
    } catch (e) {
      print('Error in myFavorite: $e');
      Get.snackbar('Error'.tr, 'An error occurred'.tr);
    }
  }

  Future<void> _loadFavouriteDetails(List<FavouriteItem> favouriteItems) async {
    try {
      print('Loading details for ${favouriteItems.length} favorite items');

      final token = await Token.getToken();
      if (token == null) return;

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

      final propertyFavourites = favouriteItems
          .where((item) => item.itemType == 'property')
          .toList();

      final carFavourites = favouriteItems
          .where((item) => item.itemType == 'vehicle')
          .toList();

      print('Property favorites: ${propertyFavourites.length}');
      print('Car favorites: ${carFavourites.length}');

      final List<Property> favouriteProperties = [];
      for (var fav in propertyFavourites) {
        try {
          final response = await http.get(
            Uri.parse('${Token.baseUrl1}/api/renter/property/${fav.itemId}'),
            headers: headers,
          );

          if (response.statusCode == 200) {
            final propertyData = json.decode(response.body);
            final property = Property.fromJson(
                propertyData is Map ? propertyData : propertyData['data'] ?? {}
            );
            favouriteProperties.add(property);
            print('Loaded property: ${property.id}');
          } else {
            print('Failed to load property ${fav.itemId}: ${response.statusCode}');
          }
        } catch (e) {
          print('Error loading property ${fav.itemId}: $e');
        }
      }

      final List<Car> favouriteCars = [];
      for (var fav in carFavourites) {
        try {
          final response = await http.get(
            Uri.parse('${Token.baseUrl1}/api/car/${fav.itemId}'), // FIXED
            headers: headers,
          );

          print('Car ${fav.itemId} response: ${response.statusCode}');

          if (response.statusCode == 200) {
            final carData = json.decode(response.body);
            final car = Car.fromJson(
                carData is Map ? carData : carData['data'] ?? {}
            );
            favouriteCars.add(car);
            print('Loaded car: ${car.id} - ${car.brand} ${car.model}');
          } else {
            print('Failed to load car ${fav.itemId}: ${response.statusCode}');
            print('Response body: ${response.body}');

            try {
              final altResponse = await http.get(
                Uri.parse('${Token.baseUrl1}/api/renter/vehicle/${fav.itemId}'),
                headers: headers,
              );

              if (altResponse.statusCode == 200) {
                final carData = json.decode(altResponse.body);
                final car = Car.fromJson(
                    carData is Map ? carData : carData['data'] ?? {}
                );
                favouriteCars.add(car);
                print('Loaded car using alternative endpoint: ${car.id}');
              }
            } catch (altError) {
              print('Alternative endpoint also failed: $altError');
            }
          }
        } catch (e) {
          print('Error loading car ${fav.itemId}: $e');
        }
      }

      dataController.setFavoriteProperties(favouriteProperties);
      dataController.setFavoriteCars(favouriteCars);

      print('Updated favorite properties: ${favouriteProperties.length}');
      print('Updated favorite cars: ${favouriteCars.length}');

    } catch (e) {
      print('Error loading favourite details: $e');
    }
  }

  Future<void> deleteFavorite(int itemId, String itemType) async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        Get.snackbar('Error'.tr, 'Please login first'.tr);
        return;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

      final response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/myfavorit'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final List<dynamic> favoritesList = responseData is List
            ? responseData
            : responseData['data'] ?? [];

        final favoriteItem = favoritesList.firstWhere(
              (fav) => fav['item_type'] == itemType && fav['item_id'] == itemId,
          orElse: () => null,
        );

        if (favoriteItem == null) {
          print('Favorite not found for $itemType ID: $itemId');
          Get.snackbar('Error'.tr, 'Favorite not found'.tr);
          return;
        }

        final favoriteId = favoriteItem['id'];

        final deleteResponse = await http.delete(
          Uri.parse('${Token.baseUrl1}/api/renter/favorites/$favoriteId'),
          headers: headers,
        );

        if (deleteResponse.statusCode == 200) {
          print('Favorite deleted successfully');
          if (itemType == 'property') {
            dataController.removePropertyFavorite(itemId);
          } else {
            dataController.removeCarFavorite(itemId);
          }
          Get.snackbar('Success'.tr, 'Removed from favorites'.tr);
        } else {
          print('Failed to delete favorite: ${deleteResponse.statusCode}');
          Get.snackbar('Error'.tr, 'Failed to remove from favorites'.tr);
        }
      } else {
        print('Failed to get favorites: ${response.statusCode}');
        Get.snackbar('Error'.tr, 'Failed to load favorites'.tr);
      }
    } catch (e) {
      print('Error in deleteFavorite: $e');
      Get.snackbar('Error'.tr, 'An error occurred'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("favourite".tr),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.deepOrangeAccent,
          labelColor: Colors.deepOrangeAccent,
          tabs: [
            Tab(text: "Properties".tr),
            Tab(text: "Cars".tr),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadFavourites,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
        controller: _tabController,
        children: [
          _buildPropertiesTab(),
          _buildCarsTab(),
        ],
      ),
    );
  }

  Widget _buildPropertiesTab() {
    return Obx(() {
      if (dataController.favoriteProperties.isEmpty) {
        return Center(child: Text("No favorite properties yet".tr));
      }
      return RefreshIndicator(
        onRefresh: _loadFavourites,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: dataController.favoriteProperties.length,
          itemBuilder: (context, index) {
            final property = dataController.favoriteProperties[index];
            return _buildPropertyCard(property);
          },
        ),
      );
    });
  }

  Widget _buildCarsTab() {
    return Obx(() {
      if (dataController.favoriteCars.isEmpty) {
        return Center(child: Text("No favorite cars yet".tr));
      }
      return RefreshIndicator(
        onRefresh: _loadFavourites,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: dataController.favoriteCars.length,
          itemBuilder: (context, index) {
            final car = dataController.favoriteCars[index];
            return _buildCarCard(car);
          },
        ),
      );
    });
  }

  Widget _buildPropertyCard(Property property) {
    final int propertyId = property.id ?? 0;
    if (propertyId == 0) return SizedBox();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => Get.to(() => Details(
          property: property,
          isFavorite: true,
          onFavoriteToggle: () {
            dataController.removePropertyFavorite(propertyId);
            setState(() {});
          },
        )),
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              property.images.isNotEmpty
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  property.images.first,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.home, size: 40, color: Colors.grey),
                ),
              )
                  : Icon(Icons.home, size: 40, color: Colors.grey),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.type ?? 'Property',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16),
                    ),
                    SizedBox(height: 4),
                    Text(property.price ?? '',
                        style: TextStyle(color: Colors.green)),
                    SizedBox(height: 4),
                    Text(property.city ?? '',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.favorite, color: Colors.red),
                onPressed: () async {
                  final favoriteManager = FavoriteManager.instance;
                  await favoriteManager.togglePropertyFavorite(property.id!, property);
                  setState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCarCard(Car car) {
    final int carId = car.id ?? 0;
    if (carId == 0) return SizedBox();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => Get.to(() => DetailCars(
          car: car,
          isFavorite: true,
          onFavoriteToggle: () {
            dataController.removeCarFavorite(carId);
            setState(() {});
          },
        )),
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              car.images.isNotEmpty
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  car.images.first,
                  width: 60,
                  height: 60,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.directions_car, size: 40, color: Colors.grey),
                ),
              )
                  : Icon(Icons.directions_car, size: 40, color: Colors.grey),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${car.brand ?? ''} ${car.model ?? ''}",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16),
                    ),
                    SizedBox(height: 4),
                    Text(car.price ?? '',
                        style: TextStyle(color: Colors.green)),
                    SizedBox(height: 4),
                    Text('${car.year ?? ''} • ${car.city ?? ''}',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.favorite, color: Colors.red),
                onPressed: () async {
                  final favoriteManager = FavoriteManager.instance;
                  await favoriteManager.toggleCarFavorite(car.id!, car);
                  setState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}