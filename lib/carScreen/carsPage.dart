import 'dart:convert';

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_estate/Fvourite/DataController.dart';
import 'package:real_estate/Fvourite/Favourit.dart';
import 'package:real_estate/Theme/ThemeController.dart';
import 'package:real_estate/Lists/Car.dart';
import '../Fvourite/FavoriteService.dart';
import '../Fvourite/favourit_Manager.dart';
import '../Token.dart';
import 'DetailCars.dart';
import 'brand_list.dart';
import 'package:http/http.dart' as http;


class Cars_Page extends StatefulWidget {
  @override
  _Cars_Page_PageState createState() => _Cars_Page_PageState();
}

class _Cars_Page_PageState extends State<Cars_Page> {
  final DataController dataController = Get.find();
  final ThemeController themeController = Get.find();
  final FavoriteService favoriteService = FavoriteService();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    await dataController.getVehicles();
    setState(() => _isLoading = false);
  }

  void _showSearchDialog() {
    Get.dialog(
      AlertDialog(
        title: Text('Search Cars'.tr),
        content: TextField(
          decoration: InputDecoration(hintText: 'Enter search term'.tr),
          onChanged: (value) => dataController.filterCars(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () {
              dataController.resetCarsFilter();
              Get.back();
            },
            child: Text('Reset'.tr),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            BrandList(onBrandSelected: _onBrandSelected),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(
                    vertical: 10, horizontal: 23),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSortRow(),
                    Expanded(child: _buildCarsList()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 24, color: Colors.black87),
              children: [
                TextSpan(
                    text: 'Choose a Car'.tr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: themeController.isDarkMode.value
                          ? Colors.white
                          : Colors.black,
                    )
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.favorite, color: Colors.red),
                onPressed: () => Get.to(() => FavouriteScreen()),
              ),
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _showSearchDialog(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSortRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "Available cars".tr,
          style: TextStyle(
              color: themeController.isDarkMode.value
                  ? Colors.white
                  : Colors.black,
              fontSize: 20, fontWeight: FontWeight.w500),
        ),
        IconButton(
          onPressed: _showSortOptions,
          icon: const Icon(Icons.sort),
        ),
      ],
    );
  }

  void _showSortOptions() {
    Get.bottomSheet(
      Obx(() =>
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.price_change),
                title: Text(
                  "Lowest Price".tr,
                  style: TextStyle(
                    color: themeController.isDarkMode.value
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                onTap: () {
                  dataController.sortCars(descending: false);
                  Get.back();
                },
              ),
              ListTile(
                leading: Icon(Icons.price_change),
                title: Text(
                  "Highest Price".tr,
                  style: TextStyle(
                    color: themeController.isDarkMode.value
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                onTap: () {
                  dataController.sortCars(descending: true);
                  Get.back();
                },
              ),
              ListTile(
                leading: Icon(Icons.clear),
                title: Text(
                  "Clear Filter".tr,
                  style: TextStyle(
                    color: themeController.isDarkMode.value
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                onTap: () {
                  dataController.resetCarsFilter();
                  Get.back();
                },
              ),
            ],
          )),
      backgroundColor: themeController.isDarkMode.value
          ? Colors.grey[800]
          : Colors.white,
    );
  }

  void _onBrandSelected(int index) {
    if (index == 0) {
      dataController.resetCarsFilter();
    } else {
      String selectedBrand;
      switch (index) {
        case 1:
          selectedBrand = "Ford";
          break;
        case 2:
          selectedBrand = "Mercedes";
          break;
        case 3:
          selectedBrand = "audi";
          break;
        default:
          selectedBrand = "";
      }
      dataController.filterCarsByBrand(selectedBrand);
    }
  }

  Widget _buildCarsList() {
    return Obx(() =>
        RefreshIndicator(
          onRefresh: () async => await dataController.getVehicles(),
          child: ListView.builder(
            itemCount: dataController.filteredCars.length,
            itemBuilder: (context, index) {
              final car = dataController.filteredCars[index];
              return _buildCarCard(car, index);
            },
          ),
        ));
  }

  Widget _buildCarCard(Car car, int index) {
    return Container(
      height: 200,
      margin: const EdgeInsets.only(bottom: 20),
      child: Stack(
        children: [


          Positioned(
            top: 30,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(left: 20, top: 20),
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: themeController.isDarkMode.value
                    ? Colors.blueGrey[800]
                    : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    spreadRadius: 0.5,
                    blurRadius: 15,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                            car.brand!,
                            style: TextStyle(
                              color: themeController.isDarkMode.value
                                  ? Colors.white
                                  : Colors.black,
                              fontFamily: 'Alegreya',
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                            )
                        ),
                        Text(
                          car.model!,
                          style: TextStyle(
                            color: themeController.isDarkMode.value
                                ? Colors.white
                                : Colors.black,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            TextSpan(text: car.price,
                                style: TextStyle(
                                    color: themeController.isDarkMode.value
                                        ? Colors.white
                                        : Colors.black)),
                            TextSpan(
                              text: '/day'.tr,
                              style: TextStyle(
                                  color: themeController.isDarkMode.value
                                      ? Colors.white
                                      : Colors.black),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 130,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () =>
                              Get.to(() =>
                                  DetailCars(
                                    car: car,
                                    isFavorite: dataController.isCarFavorite(
                                        index),
                                    onFavoriteToggle: () => favoriteService.toggleCarFavorite(index),

                                  )),
                          child: Text(
                            "Details".tr,
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 18,
                              color: Colors.deepOrangeAccent
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: Colors.grey[200],
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(20),
                                bottomRight: Radius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 5,
            left: 15,
            child: Image.network(
              car.images.first,
              width: 150,
              height: 100,
            ),
          ),
          Positioned(
            bottom: 35,
            left: 140,
            child: Obx(() {
              final favoriteManager = FavoriteManager.instance;
              final isFavorite = favoriteManager.isCarFavorite(car.id!);
              return GestureDetector(
                onTap: () async {
                  await favoriteManager.toggleCarFavorite(car.id!, car);
                },
                child: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : Colors.grey,
                  size: 28,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

}