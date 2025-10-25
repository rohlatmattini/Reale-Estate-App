

import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:real_estate/Lists/Car.dart';
import 'package:real_estate/Lists/Property.dart';
import 'package:http/http.dart' as http;
import '../Lists/Advertisement.dart';
import '../Token.dart';

class DataController extends GetxController {
  final RxList<Property> properties = <Property>[].obs;
  final RxList<Property> filteredProperties = <Property>[].obs;
  final RxList<Car> cars = <Car>[].obs;
  final RxList<Car> filteredCars = <Car>[].obs;

  final RxList<Property> favoriteProperties = <Property>[].obs;
  final RxList<Car> favoriteCars = <Car>[].obs;

  final RxList<AdvertisementProperty> advertisementProperties = <AdvertisementProperty>[].obs;
  final RxList<AdvertisementVehicle> advertisementVehicles = <AdvertisementVehicle>[].obs;



  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadFavorites();
    loadData();
  }

  Future<void> loadData() async {
    try {
      isLoading(true);
      await Future.wait([getProperties(), getVehicles()]);
    } finally {
      isLoading(false);
    }
  }

  Future<void> getAdvertisementProperty() async {
    try {
      final token = await Token.getToken();
      if (token == null) return;

      var response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/properties/featured'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        advertisementProperties.assignAll(
            (jsonData['data'] as List).map((e) =>
                AdvertisementProperty.fromJson(e)).toList()
        );
      }
    } catch (e) {
      print('Error fetching property ads: $e');
    }
  }

  Future<void> getAdvertisementVehicle() async {
    try {
      final token = await Token.getToken();
      if (token == null) return;

      var response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/vehicles/featured'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        advertisementVehicles.assignAll(
            (jsonData['data'] as List).map((e) =>
                AdvertisementVehicle.fromJson(e)).toList()
        );
      }
    } catch (e) {
      print('Error fetching vehicle ads: $e');
    }
  }

  Future<void> getProperties() async {
    try {
      isLoading(true);
      final token = await Token.getToken();
      if (token == null) {
        print('No token found');
        return;
      }

      var response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/properties'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final jsonList = jsonDecode(response.body) as List;
        properties.assignAll(
            jsonList.map((e) => Property.fromJson(e)).toList());
        filteredProperties.assignAll(properties);
      } else {
        print('Error: ${response.statusCode}');
      }
    } catch (e) {
      print('Exception: $e');
    } finally {
      isLoading(false);
      update();
    }
  }

  Future<void> getVehicles() async {
    try {
      isLoading(true);
      final token = await Token.getToken();
      if (token == null) {
        print('No token found');
        return;
      }

      var response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/renter/vehicles'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );

      if (response.statusCode == 200) {
        final jsonList = jsonDecode(response.body) as List<dynamic>;
        cars.assignAll(jsonList.map((json) => Car.fromJson(json)).toList());
        filteredCars.assignAll(cars);
      } else {
        print(response.reasonPhrase);
      }
    } finally {
      isLoading(false);
    }
  }

  void setFavoriteProperties(List<Property> properties) {
    favoriteProperties.assignAll(properties);
    update();
  }

  void setFavoriteCars(List<Car> cars) {
    favoriteCars.assignAll(cars);
    update();
  }

  void removePropertyFavorite(int propertyId) {
    favoriteProperties.removeWhere((property) => property.id == propertyId);
    update();
  }

  void removeCarFavorite(int carId) {
    favoriteCars.removeWhere((car) => car.id == carId);
    update();
  }

  void filterCarsByBrand(String brand) {
    filteredCars.assignAll(
        cars.where((car) => car.brand?.toLowerCase() == brand.toLowerCase())
            .toList()
    );
  }

  void filterProperties(String query) {
    if (query.isEmpty) {
      filteredProperties.assignAll(properties);
      return;
    }

    final queryLower = query.toLowerCase();

    filteredProperties.assignAll(
        properties.where((property) =>
        (property.title?.toLowerCase().contains(queryLower) ?? false) ||
            (property.type?.toLowerCase().contains(queryLower) ?? false) ||
            (property.city?.toLowerCase().contains(queryLower) ?? false) ||
            (property.address?.toLowerCase().contains(queryLower) ?? false))
            .toList()
    );
  }

  void filterCars(String query) {
    filteredCars.assignAll(
        cars.where((car) =>
        (car.brand?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
            (car.model?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
            (car.city?.toLowerCase().contains(query.toLowerCase()) ?? false))
            .toList()
    );
  }

  int _parsePrice(String? price) {
    if (price == null) return 0;
    return int.tryParse(price.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
  }

  void sortProperties({bool descending = true}) {
    filteredProperties.sort((a, b) {
      final priceA = _parsePrice(a.price);
      final priceB = _parsePrice(b.price);
      return descending ? priceB.compareTo(priceA) : priceA.compareTo(priceB);
    });
    update();
  }

  void sortCars({bool descending = true}) {
    filteredCars.sort((a, b) {
      final priceA = _parsePrice(a.price);
      final priceB = _parsePrice(b.price);
      return descending ? priceB.compareTo(priceA) : priceA.compareTo(priceB);
    });
    update();
  }

  void resetPropertiesFilter() {
    filteredProperties.assignAll(properties);
    update();
  }

  void resetCarsFilter() {
    filteredCars.assignAll(cars);
    update();
  }

  Car? getCarById(int id) {
    try {
      return cars.firstWhere((car) => car.id == id);
    } catch (e) {
      return null;
    }
  }

  void filterPropertiesByType(String type) {
    filteredProperties.assignAll(
      properties.where((p) => p.type == type).toList(),
    );
    update();
  }

  final favoritePropertiesIndices = <int>{}.obs;
  final favoriteCarsIndices = <int>{}.obs;

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final propertiesFavJson = prefs.getString('favorite_properties');
    if (propertiesFavJson != null) {
      favoritePropertiesIndices.assignAll(
        (json.decode(propertiesFavJson) as List<dynamic>)
            .map((e) => e as int)
            .where((index) => index >= 0 && index < properties.length)
            .toSet(),
      );
    }

    final carsFavJson = prefs.getString('favorite_cars');
    if (carsFavJson != null) {
      favoriteCarsIndices.assignAll(
        (json.decode(carsFavJson) as List<dynamic>)
            .map((e) => e as int)
            .where((index) => index >= 0 && index < cars.length)
            .toSet(),
      );
    }
  }

  Future<void> saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
        'favorite_properties',
        json.encode(favoritePropertiesIndices.toList())
    );

    await prefs.setString(
        'favorite_cars',
        json.encode(favoriteCarsIndices.toList())
    );
  }

  void togglePropertyFavorite(int index) {
    if (favoritePropertiesIndices.contains(index)) {
      favoritePropertiesIndices.remove(index);
    } else {
      favoritePropertiesIndices.add(index);
    }
    saveFavorites();
    update();
  }

  bool isPropertyFavorite(int index) {
    return favoritePropertiesIndices.contains(index);
  }

  void toggleCarFavorite(int index) {
    if (favoriteCarsIndices.contains(index)) {
      favoriteCarsIndices.remove(index);
    } else {
      favoriteCarsIndices.add(index);
    }
    saveFavorites();
    update();
  }

  bool isCarFavorite(int index) {
    return favoriteCarsIndices.contains(index);
  }

  void removeFromFavorites(int index) {
    if (favoritePropertiesIndices.contains(index)) {
      favoritePropertiesIndices.remove(index);
      saveFavorites();
      update();
    }
  }
  void updateCarFavoriteStatus(int carId, bool isFavorite) {
    final index = cars.indexWhere((car) => car.id == carId);
    if (index != -1) {
      if (isFavorite) {
        favoriteCarsIndices.add(index);
      } else {
        favoriteCarsIndices.remove(index);
      }
      saveFavorites();
      update();
    }
  }

  void updatePropertyFavoriteStatus(int propertyId, bool isFavorite) {
    final index = properties.indexWhere((property) => property.id == propertyId);
    if (index != -1) {
      if (isFavorite) {
        favoritePropertiesIndices.add(index);
      } else {
        favoritePropertiesIndices.remove(index);
      }
      saveFavorites();
      update();
    }
  }


}