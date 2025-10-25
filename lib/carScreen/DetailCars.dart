import 'dart:convert';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:real_estate/Theme/ThemeController.dart';
import '../Fvourite/DataController.dart';
import '../Fvourite/FavoriteService.dart';
import '../Fvourite/favourit_Manager.dart';
import '../InquiryPage.dart';
import '../Lists/Car.dart';
import '../MapPage.dart';
import '../Star_Rating.dart';
import '../Token.dart';
import 'package:intl/intl.dart';


class DetailCars extends StatefulWidget {
  final Car car;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  DetailCars({
    Key? key,
    required this.car,
    required this.isFavorite,
    required this.onFavoriteToggle,
  }) : super(key: key);
  @override
  _DetailCarsState createState() => _DetailCarsState();
}

class _DetailCarsState extends State<DetailCars> {
  late bool _isFavorite;
  int currentIndex = 0;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false; // Added loading state
  late double value = 0.0;
  final DataController dataController = Get.find();


  void _openMap() async {
    LatLng? location;
    bool hasValidCoordinates = false;

    // التحقق من أن الإحداثيات ليست صفرية وليست null
    if (widget.car.lat != null &&
        widget.car.lng != null &&
        widget.car.lat != 0.0 &&
        widget.car.lng != 0.0) {
      location = LatLng(widget.car.lat!, widget.car.lng!);
      hasValidCoordinates = true;
      print('Using valid coordinates: ${widget.car.lat}, ${widget.car.lng}');
    } else if (widget.car.city != null && widget.car.city!.isNotEmpty) {
      print('Coordinates are invalid (0.0, 0.0), using city name: ${widget.car
          .city}');
      location = await _getCoordinatesFromCity(widget.car.city!);
    }

    if (location != null) {
      print('Opening map with location: $location');
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              MapPage(
                initialLocation: location,
                cityName: widget.car.city,
                isSelectMode: false,
              ),
        ),
      );
    } else {
      print('No valid location available');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location not available'.tr)),
      );
    }
  } // دالة مساعدة لتحويل اسم المدينة إلى إحداثيات

  Future<LatLng?> _getCoordinatesFromCity(String cityName) async {
    try {
      print('Getting coordinates for city: $cityName');

      // إضافة الدولة لتحسين دقة النتائج
      String searchQuery = '$cityName, Syria';

      List<Location> locations = await locationFromAddress(searchQuery);

      if (locations.isNotEmpty) {
        LatLng result = LatLng(
            locations.first.latitude, locations.first.longitude);
        print('Found coordinates for $cityName: $result');
        return result;
      } else {
        print('No coordinates found for city: $cityName');
        return null;
      }
    } catch (e) {
      print('Error getting coordinates for $cityName: $e');
      return null;
    }
  }


  void updateRating(double rating) {
    setState(() {
      value = rating;
    });
  }

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
  }

  void _next() {
    setState(() {
      currentIndex = (currentIndex + 1) % widget.car.images.length;
    });
  }

  void _prev() {
    setState(() {
      currentIndex = (currentIndex - 1) % widget.car.images.length;
    });
  }


  Future<bool> postfavourite() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login first'.tr)),
        );
        return false;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request(
          'POST', Uri.parse('${Token.baseUrl1}/api/renter/favorit'));
      request.body = json.encode({
        "item_type": "vehicle",
        "item_id": widget.car.id,
      });
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        print(await response.stream.bytesToString());
        return true;
      } else {
        print('Failed with status: ${response.statusCode} - ${response
            .reasonPhrase}');
        return false;
      }
    } catch (e) {
      print('Error in postfavourite: $e');
      return false;
    }
  }


  Future<bool> deletefavorite() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login first'.tr)),
        );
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
        final favoritesData = json.decode(
            await favoritesResponse.stream.bytesToString());

        dynamic favoriteEntry;
        if (favoritesData is List) {
          favoriteEntry = favoritesData.firstWhere(
                (fav) =>
            fav['item_type'] == 'vehicle' && fav['item_id'] == widget.car.id,
            orElse: () => null,
          );
        } else if (favoritesData['data'] is List) {
          favoriteEntry = (favoritesData['data'] as List).firstWhere(
                (fav) =>
            fav['item_type'] == 'vehicle' && fav['item_id'] == widget.car.id,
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
          print('Failed to delete favorite: ${deleteResponse
              .statusCode} - ${deleteResponse.reasonPhrase}');
          return false;
        }
      } else {
        print('Failed to get favorites: ${favoritesResponse
            .statusCode} - ${favoritesResponse.reasonPhrase}');
        return false;
      }
    } catch (e) {
      print('Error in deletefavorite: $e');
      return false;
    }
  }

  postRating() async {
    final token = await Token.getToken();
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer $token',
      'Content-Type': 'application/json'
    };
    var request = http.Request(
        'POST', Uri.parse('${Token.baseUrl1}/api/renter/rate'));
    request.body = json.encode({
      "item_type": "vehicle",
      "item_id": widget.car.id,
      "rating": value
    });
    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      print(await response.stream.bytesToString());

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Thank you for your rating!'.tr)),
      );
    }
    else {
      print(response.reasonPhrase);
    }
  }

  Future<double> getRate() async {
    final token = await Token.getToken();
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer $token',
    };
    var request = http.Request('GET',
        Uri.parse(
            '${Token.baseUrl1}/api/renter/item-rate/vehicle/${widget.car
                .id}'));

    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      final responseData = json.decode(await response.stream.bytesToString());
      return double.tryParse(responseData['rating'].toString()) ?? 0.0;
    } else {
      print(response.reasonPhrase);
      return 0.0;
    }
  }
  Future<Map<String, dynamic>?> checkBookedDates() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login first'.tr)),
        );
        return null;
      }

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request('GET', Uri.parse('${Token.baseUrl1}/api/renter/date'));
      request.body = json.encode({
        "item_type": "vehicle",
        "item_id": widget.car.id,
      });
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        final responseData = json.decode(await response.stream.bytesToString());
        return responseData;
      } else {
        print('Failed to check dates: ${response.statusCode} - ${response.reasonPhrase}');
        return null;
      }
    } catch (e) {
      print('Error in checkBookedDates: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> createBooking() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login first'.tr)),
        );
        return null;
      }

      final DateFormat formatter = DateFormat('yyyy-MM-dd');
      final String fromDateStr = formatter.format(_startDate!);
      final String toDateStr = formatter.format(_endDate!);

      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/renter/Booking'));
      request.body = json.encode({
        "item_type": "vehicle",
        "item_id": widget.car.id,
        "from_date": fromDateStr,
        "to_date": toDateStr
      });
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        final responseData = json.decode(await response.stream.bytesToString());
        return responseData;
      } else {
        print('Failed to create booking: ${response.statusCode} - ${response.reasonPhrase}');
        return null;
      }
    } catch (e) {
      print('Error in createBooking: $e');
      return null;
    }
  }

  bool hasDateConflict(List<dynamic> bookedPeriods, DateTime startDate, DateTime endDate) {
    for (var period in bookedPeriods) {
      if (period['status'] == 'approved') {
        DateTime bookedStart = DateTime.parse(period['from_date']);
        DateTime bookedEnd = DateTime.parse(period['to_date']);

        if (startDate.isBefore(bookedEnd) && endDate.isAfter(bookedStart)) {
          return true;
        }
      }
    }
    return false;
  }

  void Book_Car() async {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select dates first'.tr)),
      );
      return;
    }

    if (_startDate!.isAfter(_endDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Start date must be before end date'.tr)),
      );
      return;
    }

    if (_startDate!.isBefore(DateTime.now().subtract(Duration(days: 1)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Start date cannot be in the past'.tr)),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final bookedDates = await checkBookedDates();

      if (bookedDates != null && bookedDates['booked_periods'] != null) {
        if (hasDateConflict(bookedDates['booked_periods'], _startDate!, _endDate!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('This car is already booked for the selected dates'.tr)),
          );
          return;
        }
      }

      final bookingResult = await createBooking();

      if (bookingResult != null) {


        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(bookingResult['message'] ?? 'Booking created successfully'.tr)),
        );

        await _showRatingDialog();

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create booking'.tr)),
        );
      }
    } catch (e) {
      print('Error in Book_Car: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred'.tr)),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }




  Future<void> _showRatingDialog() async {
    double ratingValue = 0.0;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Column(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 40),
                  SizedBox(height: 10),
                  Text('Rate this Car'.tr),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('How would you rate this Car?'.tr),
                  SizedBox(height: 20),
                  RatingBar.builder(
                    initialRating: ratingValue,
                    minRating: 1,
                    direction: Axis.horizontal,
                    allowHalfRating: true,
                    itemCount: 5,
                    itemPadding: EdgeInsets.symmetric(horizontal: 4.0),
                    itemBuilder: (context, _) => Icon(
                      Icons.star,
                      color: Colors.deepOrangeAccent,
                    ),
                    onRatingUpdate: (rating) {
                      setState(() {
                        ratingValue = rating;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'.tr),
                ),
                TextButton(
                  onPressed: () async {
                    updateRating(ratingValue);
                    await postRating();

                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Thank you for your rating!'.tr)),
                    );
                  },
                  child: Text('Submit'.tr),
                ),
              ],
            );
          },
        );
      },
    );
  }












  List<Widget> _buildIndicator() {
    List<Widget> indicators = [];
    for (int i = 0; i < widget.car.images.length; i++) {
      indicators.add(
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: currentIndex == i
                ? Colors.white
                : Colors.white.withOpacity(0.5),
          ),
        ),
      );
    }
    return indicators;
  }

  ThemeController themeController=Get.find();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);


    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopMenuAndShowcase(
                car: widget.car,
                currentIndex: currentIndex,
                onNext: _next,
                onPrev: _prev,
                indicators: _buildIndicator(),
              ),
              SizedBox(height: 20),
              Container(
                margin: EdgeInsets.fromLTRB(20, 15, 0, 10),
                padding: EdgeInsets.only(right: 15),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Specifications".tr,
                        style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InquiryScreen(
                                    itemType: "vehicle",
                                    itemId: widget.car.id.toString(),
                                    // itemName: "${widget.car.brand} ${widget.car.model}",
                                    ownerId: widget.car.ownerId.toString(),
                                  ),
                                ),
                              );
                            },
                            icon: Icon(Icons.help_outline, size: 28),
                            tooltip: 'إرسال استفسار'.tr,
                          ),

                          IconButton(
                            onPressed: () async {
                              final favoriteManager = FavoriteManager.instance;
                              await favoriteManager.toggleCarFavorite(widget.car.id!, widget.car);
                              setState(() {});
                            },
                            icon: Obx(() {
                              final favoriteManager = FavoriteManager.instance;
                              final isFavorite = favoriteManager.isCarFavorite(widget.car.id!);
                              return Icon(
                                isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: isFavorite ? Colors.red : Colors.grey,
                                size: 28,
                              );
                            }),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
                          ),                  ],
                      ),

                    ]
                ),

              ),
              Container(
                width: double.infinity,
                height: 100,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Container(
                        margin: EdgeInsets.only(left: 20),
                        padding: EdgeInsets.symmetric(horizontal: 50),
                        decoration: BoxDecoration(
                          color: themeController.isDarkMode.value
                              ? Colors.blueGrey[800]
                              : Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                "assets/icons/ic_speedometer.png",
                                height: 30,
                                width: 30,
                              ),
                              SizedBox(height: 10),
                              Text(
                                widget.car.year!,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(left: 20),
                        padding: EdgeInsets.symmetric(horizontal: 50),
                        decoration: BoxDecoration(
                          color: themeController.isDarkMode.value
                              ? Colors.blueGrey[800]
                              : Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RotatedBox(
                                quarterTurns: 1,
                                child: Image.asset(
                                  "assets/icons/ic_cartopview.png",
                                  height: 30,
                                  width: 30,
                                ),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Liftback'.tr,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                margin: EdgeInsets.fromLTRB(20, 15, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Description".tr,
                      style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 10),

                    GestureDetector(
                      onTap: _openMap,
                      child: Row(
                        children: [
                          Icon(Icons.location_pin, color: Colors.deepOrangeAccent),
                          SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              widget.car.city!,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: themeController.isDarkMode.value
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ),
                          Icon(Icons.map, size: 20, color: Colors.deepOrangeAccent),
                        ],
                      ),
                    ),

                    SizedBox(height: 15),
                    Row(
                      children: [
                        Icon(Icons.attach_money_sharp,
                            color: Colors.deepOrangeAccent),
                        SizedBox(width: 5),
                        Text(
                          widget.car.price!,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Container(
          margin: EdgeInsets.symmetric(horizontal: 20),
          width: double.infinity,
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.grey[700],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: MaterialButton(
                    onPressed: _isLoading ? null : Book_Car,
                    child: _isLoading
                        ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        :  Text(
                      "Book Now".tr,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),

              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () async {
                    final DateTimeRange? picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),

                    );
                    if (picked != null) {
                      setState(() {
                        _startDate = picked.start;
                        _endDate = picked.end;
                      });
                    }
                  },
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      color: Colors.grey.withOpacity(0.4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _startDate != null && _endDate != null
                                ? "${_startDate!.day}/${_startDate!.month}/${_startDate!.year} - ${_endDate!.day}/${_endDate!.month}/${_endDate!.year}"
                                : "select Date".tr,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

            ],
          ),
        ),
      ),
    );
  }
}
class TopMenuAndShowcase extends StatefulWidget {
  final Car car;
  final int currentIndex;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final List<Widget> indicators;
  final double initialValue;

  const TopMenuAndShowcase({
    Key? key,
    required this.car,
    required this.currentIndex,
    required this.onNext,
    required this.onPrev,
    required this.indicators,
    this.initialValue = 0.0,
  }) : super(key: key);

  @override
  _TopMenuAndShowcaseState createState() => _TopMenuAndShowcaseState();
}

class _TopMenuAndShowcaseState extends State<TopMenuAndShowcase> {
  late double value;

  ThemeController themeController=Get.find();
  double _carRating = 0.0;


  @override
  @override
  void initState() {
    super.initState();
    value = widget.initialValue;
    _loadCarRating();

  }

  Future<void> _loadCarRating() async {
    bool _isLoading = false;
    try {
      setState(() => _isLoading = true);
      final rating = await getRate();
      print('Loaded rating: $rating'); // Debug print

      setState(() {
        _carRating = rating;
        value = rating;
      });
    } catch (e) {
      print('Error loading rating: $e');
      setState(() {
        _carRating = 0.0;
        value = 0.0;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }



  void updateRating(double rating) {
    setState(() {
      value = rating;
    });
  }

  Future<double> getRate() async {
    final token = await Token.getToken();
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer $token',
    };

    try {
      var request = http.Request(
        'GET',
        Uri.parse('${Token.baseUrl1}/api/renter/item-rate/vehicle/${widget.car.id}'),
      );
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        final responseData = json.decode(await response.stream.bytesToString());
        print('Rating response: $responseData');

        if (responseData['average_rating'] != null) {
          return double.tryParse(responseData['average_rating'].toString()) ?? 0.0;
        }
        else if (responseData['rating'] != null) {
          return double.tryParse(responseData['rating'].toString()) ?? 0.0;
        }
        return 0.0;
      } else {
        print('Rating API error: ${response.statusCode} - ${response.reasonPhrase}');
        return 0.0;
      }
    } catch (e) {
      print('Error in getRate: $e');
      return 0.0;
    }
  }




  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 350,
      decoration: BoxDecoration(
        color: Colors.white38,
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.only(
          bottomRight: Radius.circular(50),
          bottomLeft: Radius.circular(50),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Stack(
          children: [
            Positioned(
              top: 70,
              right: 20,
              left: 20,
              bottom: 0,
              child: GestureDetector(
                onHorizontalDragEnd: (DragEndDetails details) {
                  if (details.velocity.pixelsPerSecond.dx > 0) {
                    widget.onPrev();
                  } else if (details.velocity.pixelsPerSecond.dx < 0) {
                    widget.onNext();
                  }
                },
                child: Image.network(
                  widget.car.images[widget.currentIndex],
                  width: 300,
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              left: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    margin: EdgeInsets.fromLTRB(15, 0, 18, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          margin: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.black,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 7,
                                spreadRadius: 0.5,
                              )
                            ],
                          ),
                          child: Image.network(
                            widget.car.images.first,
                            width: 25,
                            height: 25,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${widget.car.brand}",
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                "${widget.car.model}",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FadeInUp(
                              child: Row(
                                children: [
                                  const Icon(Icons.star, color:  Colors.deepOrangeAccent),
                                  const SizedBox(width: 4),
                                  Text(
                                    _carRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
