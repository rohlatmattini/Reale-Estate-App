import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:real_estate/Drawer.dart';
import 'package:real_estate/Lists/Advertisement.dart';
import 'package:real_estate/Lists/Car.dart';
import 'package:real_estate/Lists/Property.dart';
import 'package:real_estate/carScreen/DetailCars.dart';
import 'package:real_estate/carScreen/carsPage.dart';
import 'package:real_estate/realestateScreen/Details_RealeEstate.dart';
import 'package:real_estate/realestateScreen/RealEstate_Page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'Fvourite/DataController.dart';
import 'Theme/ThemeController.dart';
import 'Token.dart';
import 'package:http/http.dart' as http;

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ThemeController themeController = Get.find();

  // final DataController dataController = Get.find();
  final DataController dataController = Get.put(DataController());
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  List<dynamic> _shuffledAds = [];
  List<Car> _filteredCars = [];
  List<Property> _filteredProperties = [];
  bool _isSearching = false;

  final List<Map<String, dynamic>> _categoryIcons = [
    {
      "icon": Icons.directions_car,
      "title": "Cars".tr,
      "page": Cars_Page(),
      "type": null
    },
    {
      "icon": Icons.apartment,
      "title": "Apartments".tr,
      "page": RealEstate_Page(filterType: "apartment"),
      "type": "apartment"
    },
    {
      "icon": Icons.store,
      "title": "Shops".tr,
      "page": RealEstate_Page(filterType: "shop"),
      "type": "shop"
    },
    {
      "icon": Icons.villa,
      "title": "Villas".tr,
      "page": RealEstate_Page(filterType: "villa"),
      "type": "villa"
    },
  ];


  @override
  void initState() {
    super.initState();
    dataController.loadData();
    dataController.getAdvertisementProperty();
    dataController.getAdvertisementVehicle();
    _searchController.addListener(_onSearchChanged);
    _pageController = PageController(initialPage: 0);
    _loadUserData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startAutoScroll();
    });

  }

////////////////////
  String email = "";
  String name = "";
  String photo = "";

  void _loadUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      email = prefs.getString("email") ?? "";
      name = prefs.getString("name") ?? "";
      photo = prefs.getString("photo") ?? "";
    });
  }

  /////////////////////

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _pageController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        if (_currentPage < dataController.advertisementProperties.length +
            dataController.advertisementVehicles.length * 3 - 1) {
          _currentPage++;
        } else {
          _currentPage = 0;
          setState(() {
            dataController.advertisementProperties.shuffle();
            dataController.advertisementVehicles.shuffle();
          });
        }
        _pageController.animateToPage(
          _currentPage,
          duration: Duration(milliseconds: 500),
          curve: Curves.easeIn,
        );
      }
    });
  }
  void _shuffleAds() {
    if (mounted) {
      setState(() {
        final random = Random();
        _shuffledAds = [...dataController.advertisementProperties, ...dataController.advertisementVehicles]
          ..shuffle(random);
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      _isSearching = query.isNotEmpty;

      if (_isSearching) {
        final priceValue = double.tryParse(query);

        _filteredCars = dataController.cars.where((car) {
          final brandMatch = car.brand?.toLowerCase().contains(query) ?? false;
          final modelMatch = car.model?.toLowerCase().contains(query) ?? false;
          final cityMatch = car.city?.toLowerCase().contains(query) ?? false;
          final yearMatch = car.year?.toString().contains(query) ?? false;

          final priceMatch = (priceValue != null && car.price != null)
              ? (() {
            final carPrice = double.tryParse(car.price!);
            return carPrice != null &&
                carPrice >= priceValue * 0.9 &&
                carPrice <= priceValue * 1.1;
          })()
              : false;

          return brandMatch || modelMatch || cityMatch || yearMatch || priceMatch;
        }).toList();

        _filteredProperties = dataController.properties.where((property) {
          final titleMatch = property.title?.toLowerCase().contains(query) ?? false;
          final typeMatch = property.type?.toLowerCase().contains(query) ?? false;
          final cityMatch = property.city?.toLowerCase().contains(query) ?? false;
          final addressMatch = property.address?.toLowerCase().contains(query) ?? false;

          final priceMatch = (priceValue != null && property.price != null)
              ? (() {
            final propPrice = double.tryParse(property.price!);
            return propPrice != null &&
                propPrice >= priceValue * 0.9 &&
                propPrice <= priceValue * 1.1;
          })()
              : false;

          return titleMatch || typeMatch || cityMatch || addressMatch || priceMatch;
        }).toList();
      }
    });
  }


  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _isSearching = false;
      _filteredCars.clear();
      _filteredProperties.clear();
    });
  }

  void _handleAdvertisementTap(dynamic ad) {
    try {
      if (ad is AdvertisementVehicle) {
        final car = Car(
          id: ad.id,
          ownerId: ad.ownerId,
          brand: ad.brand,
          model: ad.model,
          year: ad.year,
          price: ad.price,
          city: ad.city,
          images: ad.images,
          status: ad.status,
          createdAt: ad.createdAt,
          updatedAt: ad.updatedAt,
          lat: ad.lat,
          lng:ad.lng,
        );

        final carIndex = dataController.cars.indexWhere((c) => c.id == car.id);
        if (carIndex != -1) {
          Get.to(() => DetailCars(
            car: car,
            isFavorite: dataController.isCarFavorite(carIndex),
            onFavoriteToggle: () => dataController.toggleCarFavorite(carIndex),
          ));
        }
      } else if (ad is AdvertisementProperty) {
        final property = Property(
            id: ad.id,
            ownerId: ad.ownerId,
            title: ad.title,
            description: ad.description,
            city: ad.city,
            address: ad.address,
            price: ad.price,
            type: ad.type,
            images: ad.images,
            status: ad.status,
            createdAt: ad.createdAt,
            updatedAt: ad.updatedAt,
            lat: ad.lat,
            lng: ad.lng
        );

        final propertyIndex = dataController.properties.indexWhere((p) => p.id == property.id);
        if (propertyIndex != -1) {
          Get.to(() => Details(
            property: property,
            isFavorite: dataController.isPropertyFavorite(propertyIndex),
            onFavoriteToggle: () => dataController.togglePropertyFavorite(propertyIndex),
          ));
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Could not navigate: ${e.toString()}');
    }
  }
  Widget _buildCategoryIcons() {
    if (_isSearching) {
      return SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      child: SizedBox(
        height: 100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _categoryIcons.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: InkWell(
                onTap: () {
                  if (_categoryIcons[index]["page"] != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _categoryIcons[index]["page"],
                      ),
                    );
                  } else {
                    final type = _categoryIcons[index]["type"];
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RealEstate_Page(filterType: type),
                      ),
                    );
                  }
                },
                child: Column(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: themeController.isDarkMode.value
                            ? Colors.blueGrey[800]
                            : Colors.white70,
                        border: Border.all(color: Colors.black, width: 1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _categoryIcons[index]["icon"],
                        size: 30,
                        color: themeController.isDarkMode.value
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      _categoryIcons[index]["title"],
                      style: TextStyle(
                        fontSize: 12,
                        color: themeController.isDarkMode.value
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
  Widget _buildAdvertisements() {
    if (_isSearching) {
      return SizedBox.shrink();
    }
    return Obx(() {
      if (dataController.isLoading.value) {
        return Center(child: CircularProgressIndicator());
      }

      final List<dynamic> allAds = [
        ...dataController.advertisementProperties,
        ...dataController.advertisementVehicles,
      ]..shuffle();

      if (allAds.isEmpty) {
        return SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.only(left: 16, top: 20, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 15),
              child: Text(
                "Advertisements".tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeController.isDarkMode.value
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
            SizedBox(height: 10),
            SizedBox(
              height: 170,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    onPageChanged: (int page) {
                      setState(() {
                        _currentPage = page;
                      });
                    },
                    itemCount: allAds.length * 3,
                    itemBuilder: (context, index) {
                      final actualIndex = index % allAds.length;
                      final ad = allAds[actualIndex];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: GestureDetector(
                          onTap: () => _handleAdvertisementTap(ad),
                          child: Card(
                            elevation: 5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Container(
                              color: themeController.isDarkMode.value
                                  ? Colors.blueGrey[800]
                                  : Colors.white70,
                              width: MediaQuery.of(context).size.width * 0.85,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ad.images.isNotEmpty
                                        ? Image.network(
                                      ad.images.first,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                          Icon(Icons.error, size: 50),
                                    )
                                        : Center(child: Icon(Icons.image, size: 50)),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ad is AdvertisementProperty
                                              ? ad.title
                                              : '${ad.brand} ${ad.model}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          ad is AdvertisementProperty
                                              ? ad.description
                                              : 'Year: ${ad.year}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List<Widget>.generate(
                        allAds.length,
                            (index) => Container(
                          width: 8.0,
                          height: 8.0,
                          margin: EdgeInsets.symmetric(horizontal: 4.0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentPage % allAds.length == index
                                ? Colors.deepOrangeAccent
                                : Colors.grey.withOpacity(0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSearchResults() {
    if (!_isSearching) {
      return SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_filteredCars.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 20, bottom: 10),
            child: Text(
              "Cars Search Results".tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: themeController.isDarkMode.value
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filteredCars.length,
              itemBuilder: (context, index) {
                final car = _filteredCars[index];
                final carIndex = dataController.cars.indexWhere((c) => c.id == car.id);

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () {
                      Get.to(() => DetailCars(
                        car: car,
                        isFavorite: dataController.isCarFavorite(carIndex),
                        onFavoriteToggle: () => dataController.toggleCarFavorite(carIndex),
                      ));
                    },
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Container(
                        color: themeController.isDarkMode.value
                            ? Colors.blueGrey[800]
                            : Colors.white70,
                        width: 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: car.images != null && car.images.isNotEmpty
                                  ? Image.network(
                                car.images.first,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.car_repair),
                              )
                                  : Icon(Icons.car_repair),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    car.brand ?? 'No brand',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    car.model ?? 'No model',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    '${(double.tryParse(car.price ?? '')?.toStringAsFixed(0) ?? 'N/A')} ${'SAR'.tr}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),

                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        if (_filteredProperties.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 20, bottom: 10),
            child: Text(
              "Properties Search Results".tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: themeController.isDarkMode.value
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filteredProperties.length,
              itemBuilder: (context, index) {
                final property = _filteredProperties[index];
                final propertyIndex = dataController.properties.indexWhere((p) => p.id == property.id);

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () {
                      Get.to(() => Details(
                        property: property,
                        isFavorite: dataController.isPropertyFavorite(propertyIndex),
                        onFavoriteToggle: () => dataController.togglePropertyFavorite(propertyIndex),
                      ));
                    },
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Container(
                        color: themeController.isDarkMode.value
                            ? Colors.blueGrey[800]
                            : Colors.white70,
                        width: 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: property.images != null && property.images.isNotEmpty
                                  ? Image.network(
                                property.images.first,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.home),
                              )
                                  : Icon(Icons.home),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    property.type ?? 'No type',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    property.city ?? 'No location',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    '${(double.tryParse(property.price ?? '')?.toStringAsFixed(0) ?? 'N/A')} ${'SAR'.tr}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),

                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        if (_isSearching && _filteredCars.isEmpty && _filteredProperties.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Center(
              child: Text(
                "No results found".tr,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
      ],
    );
  }


  Widget _buildCarsSection() {
    if (_isSearching) {
      return SizedBox.shrink();
    }
    return Obx(() {
      if (dataController.isLoading.value) {
        return Center(child: CircularProgressIndicator());
      }
      return Padding(
        padding: const EdgeInsets.only(left: 16, top: 20, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 15),
              child: Text(
                "Cars".tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeController.isDarkMode.value
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
            SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: Obx(() {
                if (dataController.cars.isEmpty) {
                  return Center(child: Text("No cars available".tr));
                }
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: dataController.cars.length,
                  itemBuilder: (context, index) {
                    final car = dataController.cars[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () {
                          Get.to(() => DetailCars(
                            car: car,
                            isFavorite: dataController.isCarFavorite(index),
                            onFavoriteToggle: () =>
                                dataController.toggleCarFavorite(index),
                          ));
                        },
                        child: Card(
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Container(
                            color: themeController.isDarkMode.value
                                ? Colors.blueGrey[800]
                                : Colors.white70,
                            width: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: car.images != null
                                      ? Image.network(
                                    car.images.first,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                        Icon(Icons.car_repair),
                                  )
                                      : Icon(Icons.car_repair),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        car.brand ?? 'No type',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        car.model ?? 'No model',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),

                                      Text(
                                        '${(double.tryParse(car.price ?? '')?.toStringAsFixed(0) ?? 'N/A')} \$',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.deepOrangeAccent,
                                        ),
                                      ),

                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPropertiesSection() {
    if (_isSearching) {
      return SizedBox.shrink();
    }
    return Obx(() {
      if (dataController.isLoading.value) {
        return Center(child: CircularProgressIndicator());
      }

      return Padding(
        padding: const EdgeInsets.only(left: 16, top: 20, bottom: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 15),
              child: Text(
                "Properties".tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeController.isDarkMode.value
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
            SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: Obx(() {
                if (dataController.properties.isEmpty) {
                  return Center(child: Text("No properties available".tr));
                }
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: dataController.properties.length,
                  itemBuilder: (context, index) {
                    final property = dataController.properties[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () {
                          Get.to(() => Details(
                            property: property,
                            isFavorite:
                            dataController.isPropertyFavorite(index),
                            onFavoriteToggle: () => dataController
                                .togglePropertyFavorite(index),
                          ));
                        },
                        child: Card(
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Container(
                            color: themeController.isDarkMode.value
                                ? Colors.blueGrey[800]
                                : Colors.white70,
                            width: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: property.images != null
                                      ? Image.network(
                                    property.images.first,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                        Icon(Icons.home),
                                  )
                                      : Icon(Icons.home),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        property.type ?? 'No type',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        property.city ?? 'No location',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        '${(double.tryParse(property.price ?? '')?.toStringAsFixed(0) ?? 'N/A')} \$',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.deepOrangeAccent,
                                        ),
                                      ),

                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return
      //
      Scaffold(
        drawer: MyDrawer(),
        appBar: AppBar(
          leading: Builder(
            builder: (context) => IconButton(
              icon: Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Search Bar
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
                    hintStyle: TextStyle(
                      color: themeController.isDarkMode.value
                          ? Colors.white
                          : Colors.black,
                    ),
                    filled: true,
                    fillColor: themeController.isDarkMode.value
                        ? Colors.grey[800]
                        : Colors.grey[200],
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black54),
                      borderRadius: BorderRadius.all(Radius.circular(35.0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.orange),
                      borderRadius: BorderRadius.all(Radius.circular(35.0)),
                    ),
                  ),
                ),
              ),
              _buildSearchResults(),
              _buildCategoryIcons(),

              _buildAdvertisements(),

              _buildCarsSection(),

              _buildPropertiesSection(),
            ],
          ),
        ),
        //)
      );
  }
}


