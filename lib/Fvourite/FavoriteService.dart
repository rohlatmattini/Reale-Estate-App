// services/favorite_service.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:http/http.dart' as http;

import '../Token.dart';
import 'DataController.dart';

class FavoriteService {
  final DataController dataController = Get.find();

    Future<void>  toggleCarFavorite(int index) async {
    final car = dataController.cars[index];
    final isCurrentlyFavorite = dataController.favoriteCarsIndices.contains(index);

    if (isCurrentlyFavorite) {
      dataController.favoriteCarsIndices.remove(index);
      final success = await _removeCarFromServerFavorites(car.id!);
      if (!success) {
        dataController.favoriteCarsIndices.add(index);
      }
    } else {
      dataController.favoriteCarsIndices.add(index);
      final success = await _addCarToServerFavorites(car.id!);
      if (!success) {
        dataController.favoriteCarsIndices.remove(index);
      }
    }
    dataController.saveFavorites();
    dataController.update();
  }

  Future<bool> _addCarToServerFavorites(int carId) async {
    try {
      final token = await Token.getToken();
      if (token == null) {

        return false;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/renter/favorit'));
      request.body = json.encode({
        "item_type": "vehicle",
        "item_id": carId,
      });
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        print(await response.stream.bytesToString());
        return true;
      } else {
        print('Failed with status: ${response.statusCode} - ${response.reasonPhrase}');
        return false;
      }
    } catch (e) {
      print('Error in _addCarToServerFavorites: $e');
      return false;
    }
  }

  Future<bool> _removeCarFromServerFavorites(int carId) async {
    try {
      final token = await Token.getToken();
      if (token == null) {

        return false;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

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
                (fav) => fav['item_type'] == 'vehicle' && fav['item_id'] == carId,
            orElse: () => null,
          );
        } else if (favoritesData['data'] is List) {
          favoriteEntry = (favoritesData['data'] as List).firstWhere(
                (fav) => fav['item_type'] == 'vehicle' && fav['item_id'] == carId,
            orElse: () => null,
          );
        }

        if (favoriteEntry == null) {
          print('Favorite not found for this vehicle');
          return false;
        }

        final favoriteId = favoriteEntry['id'];

        var deleteRequest = http.Request(
          'DELETE',
          Uri.parse('${Token.baseUrl1}/api/renter/favorites/$favoriteId'),
        );
        deleteRequest.headers.addAll(headers);

        http.StreamedResponse deleteResponse = await deleteRequest.send();

        if (deleteResponse.statusCode == 200) {
          print('Favorite deleted successfully');
          return true;
        } else {
          print('Failed to delete favorite: ${deleteResponse.statusCode} - ${deleteResponse.reasonPhrase}');
          return false;
        }
      } else {
        print('Failed to get favorites: ${favoritesResponse.statusCode} - ${favoritesResponse.reasonPhrase}');
        return false;
      }
    } catch (e) {
      print('Error in _removeCarFromServerFavorites: $e');
      return false;
    }
  }
}
