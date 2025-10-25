// services/favorite_manager.dart
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:real_estate/Lists/Car.dart';
import 'package:real_estate/Lists/Property.dart';
import 'package:real_estate/Token.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class FavoriteManager extends GetxController {
  static FavoriteManager get instance => Get.find();

  final RxSet<int> _favoritePropertyIds = <int>{}.obs;
  final RxSet<int> _favoriteCarIds = <int>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final propertyIds = prefs.getStringList('favorite_property_ids') ?? [];
    _favoritePropertyIds.assignAll(propertyIds.map(int.parse).toSet());

    final carIds = prefs.getStringList('favorite_car_ids') ?? [];
    _favoriteCarIds.assignAll(carIds.map(int.parse).toSet());
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      'favorite_property_ids',
      _favoritePropertyIds.map((id) => id.toString()).toList(),
    );

    await prefs.setStringList(
      'favorite_car_ids',
      _favoriteCarIds.map((id) => id.toString()).toList(),
    );
  }

  bool isPropertyFavorite(int propertyId) {
    return _favoritePropertyIds.contains(propertyId);
  }

  bool isCarFavorite(int carId) {
    return _favoriteCarIds.contains(carId);
  }

  Future<void> togglePropertyFavorite(int propertyId, Property property) async {
    final isCurrentlyFavorite = isPropertyFavorite(propertyId);

    if (isCurrentlyFavorite) {
      await _removePropertyFromFavorites(propertyId);
    } else {
      await _addPropertyToFavorites(propertyId, property);
    }

    update();
  }

  Future<void> toggleCarFavorite(int carId, Car car) async {
    final isCurrentlyFavorite = isCarFavorite(carId);

    if (isCurrentlyFavorite) {
      await _removeCarFromFavorites(carId);
    } else {
      await _addCarToFavorites(carId, car);
    }

    update();
  }

  Future<bool> _addPropertyToFavorites(int propertyId, Property property) async {
    try {
      final success = await _addToServerFavorites(propertyId, 'property');
      if (success) {
        _favoritePropertyIds.add(propertyId);
        await _saveFavorites();
        return true;
      }
      return false;
    } catch (e) {
      print('Error adding property to favorites: $e');
      return false;
    }
  }

  Future<bool> _removePropertyFromFavorites(int propertyId) async {
    try {
      final success = await _removeFromServerFavorites(propertyId, 'property');
      if (success) {
        _favoritePropertyIds.remove(propertyId);
        await _saveFavorites();
        return true;
      }
      return false;
    } catch (e) {
      print('Error removing property from favorites: $e');
      return false;
    }
  }

  Future<bool> _addCarToFavorites(int carId, Car car) async {
    try {
      final success = await _addToServerFavorites(carId, 'vehicle');
      if (success) {
        _favoriteCarIds.add(carId);
        await _saveFavorites();
        return true;
      }
      return false;
    } catch (e) {
      print('Error adding car to favorites: $e');
      return false;
    }
  }

  Future<bool> _removeCarFromFavorites(int carId) async {
    try {
      final success = await _removeFromServerFavorites(carId, 'vehicle');
      if (success) {
        _favoriteCarIds.remove(carId);
        await _saveFavorites();
        return true;
      }
      return false;
    } catch (e) {
      print('Error removing car from favorites: $e');
      return false;
    }
  }

  Future<bool> _addToServerFavorites(int itemId, String itemType) async {
    try {
      final token = await Token.getToken();
      if (token == null) return false;

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/renter/favorit'));
      request.body = json.encode({
        "item_type": itemType,
        "item_id": itemId,
      });
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();
      return response.statusCode == 200;
    } catch (e) {
      print('Error adding to server favorites: $e');
      return false;
    }
  }

  Future<bool> _removeFromServerFavorites(int itemId, String itemType) async {
    try {
      final token = await Token.getToken();
      if (token == null) return false;

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

      // الحصول على قائمة المفضلة
      var favoritesRequest = http.Request(
        'GET',
        Uri.parse('${Token.baseUrl1}/api/renter/myfavorit'),
      );
      favoritesRequest.headers.addAll(headers);

      http.StreamedResponse favoritesResponse = await favoritesRequest.send();

      if (favoritesResponse.statusCode == 200) {
        final favoritesData = json.decode(await favoritesResponse.stream.bytesToString());

        dynamic favoriteEntry;
        if (favoritesData is List) {
          favoriteEntry = favoritesData.firstWhere(
                (fav) => fav['item_type'] == itemType && fav['item_id'] == itemId,
            orElse: () => null,
          );
        } else if (favoritesData['data'] is List) {
          favoriteEntry = (favoritesData['data'] as List).firstWhere(
                (fav) => fav['item_type'] == itemType && fav['item_id'] == itemId,
            orElse: () => null,
          );
        }

        if (favoriteEntry == null) return false;

        final favoriteId = favoriteEntry['id'];

        var deleteRequest = http.Request(
          'DELETE',
          Uri.parse('${Token.baseUrl1}/api/renter/favorites/$favoriteId'),
        );
        deleteRequest.headers.addAll(headers);

        http.StreamedResponse deleteResponse = await deleteRequest.send();
        return deleteResponse.statusCode == 200;
      }
      return false;
    } catch (e) {
      print('Error removing from server favorites: $e');
      return false;
    }
  }



  Set<int> get favoritePropertyIds => _favoritePropertyIds;

  Set<int> get favoriteCarIds => _favoriteCarIds;
}