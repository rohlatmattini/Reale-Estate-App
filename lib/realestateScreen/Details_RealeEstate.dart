import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../Fvourite/DataController.dart';
import '../Fvourite/favourit_Manager.dart';
import '../InquiryPage.dart';
import '../MapPage.dart';
import '../Lists/Property.dart';
import '../Theme/ThemeController.dart';
import '../Token.dart';

class Details extends StatefulWidget {
  final Property property;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;

  const Details({
    Key? key,
    required this.property,
    required this.isFavorite,
    required this.onFavoriteToggle,
  }) : super(key: key);

  @override
  _DetailsState createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  late bool _isFavorite;
  late double value = 0.0;
  int currentIndex = 0;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;
  double _propertyRating = 0.0;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
    _loadPropertyRating();
  }


  Future<void> _loadPropertyRating() async {
    try {
      setState(() => _isLoading = true);
      final rating = await getRate();
      print('Loaded rating: $rating'); // Debug print

      setState(() {
        _propertyRating = rating;
        value = rating;
      });
    } catch (e) {
      print('Error loading rating: $e');
      setState(() {
        _propertyRating = 0.0;
        value = 0.0;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }
  postRating() async{
    final token = await Token.getToken();
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer $token',
      'Content-Type': 'application/json'
    };
    var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/renter/rate'));
    request.body = json.encode({
      "item_type": "property",
      "item_id": widget.property.id,
      "rating": value
    });
    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      print(await response.stream.bytesToString());
    }
    else {
      print(response.reasonPhrase);
    }

  }

  // جميع الدوال المساعدة تبقى كما هي (postfavourite, deletefavorite, getRate, postRating, etc.)
  // ... [كل الدوال المساعدة تبقى كما هي] ...



  Future<double> getRate() async {
    final token = await Token.getToken();
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer $token',
    };

    try {
      var request = http.Request(
        'GET',
        Uri.parse('${Token.baseUrl1}/api/renter/item-rate/property/${widget.property.id}'),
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

  // دالة للتحقق من التواريخ المحجوزة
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
        "item_type": "property",
        "item_id": widget.property.id,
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

// دالة لإنشاء الحجز
  Future<Map<String, dynamic>?> createBooking() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login first'.tr)),
        );
        return null;
      }

      // تنسيق التواريخ بشكل صحيح (YYYY-MM-DD)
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
        "item_type": "property",
        "item_id": widget.property.id,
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

// دالة للتحقق من تعارض التواريخ مع الحجوزات الموافق عليها
  bool hasDateConflict(List<dynamic> bookedPeriods, DateTime startDate, DateTime endDate) {
    for (var period in bookedPeriods) {
      // التحقق من أن الحجز موافق عليه (status = 'approved')
      if (period['status'] == 'approved') {
        DateTime bookedStart = DateTime.parse(period['from_date']);
        DateTime bookedEnd = DateTime.parse(period['to_date']);

        // التحقق من التعارض بين الفترات
        if (startDate.isBefore(bookedEnd) && endDate.isAfter(bookedStart)) {
          return true; // يوجد تعارض
        }
      }
    }
    return false; // لا يوجد تعارض
  }

  void book_property() async {
    // التحقق من اختيار التواريخ
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select dates first'.tr)),
      );
      return;
    }

    // التحقق من أن تاريخ البداية قبل النهاية
    if (_startDate!.isAfter(_endDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Start date must be before end date'.tr)),
      );
      return;
    }

    // التحقق من أن التاريخ ليس في الماضي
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
      // 1. التحقق من التواريخ المحجوزة
      final bookedDates = await checkBookedDates();

      if (bookedDates != null && bookedDates['booked_periods'] != null) {
        // 2. التحقق من التعارض مع الحجوزات الموافق عليها فقط
        if (hasDateConflict(bookedDates['booked_periods'], _startDate!, _endDate!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('This car is already booked for the selected dates'.tr)),
          );
          return;
        }
      }

      // 3. إذا لا يوجد تعارض، إنشاء الحجز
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
                  Text('Rate this property'.tr),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('How would you rate this property?'.tr),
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

  void updateRating(double rating) {
    setState(() {
      value = rating;
    });
  }


  void _toggleFavorite() async {
    final newFavoriteState = !_isFavorite;
    final dataController = Get.find<DataController>();

    setState(() {
      _isFavorite = newFavoriteState;
    });

    try {
      bool success;

      if (newFavoriteState) {
        success = await postfavourite();
      } else {
        success = await deletefavorite();
      }

      if (success) {
        // تحديث حالة المفضلة في الـ DataController
        dataController.updatePropertyFavoriteStatus(widget.property.id!, newFavoriteState);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newFavoriteState
                ? 'Added to favorites'.tr
                : 'Removed from favorites'.tr),
          ),
        );
      } else {
        setState(() {
          _isFavorite = !newFavoriteState;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update favorites'.tr)),
        );
      }
    } catch (e) {
      setState(() {
        _isFavorite = !newFavoriteState;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred'.tr)),
      );
      print('Error in _toggleFavorite: $e');
    }

    widget.onFavoriteToggle();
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

      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/renter/favorit'));
      request.body = json.encode({
        "item_type": "property",
        "item_id": widget.property.id,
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

      // First, get the favorite ID for this property
      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
      };

      // Get user's favorites to find the favorite ID for this property
      var favoritesRequest = http.Request(
        'GET',
        Uri.parse('${Token.baseUrl1}/api/renter/myfavorit'),
      );
      favoritesRequest.headers.addAll(headers);

      http.StreamedResponse favoritesResponse = await favoritesRequest.send();

      if (favoritesResponse.statusCode == 200) {
        final favoritesData = json.decode(await favoritesResponse.stream.bytesToString());

        // Find the favorite entry for this property
        dynamic favoriteEntry;
        if (favoritesData is List) {
          favoriteEntry = favoritesData.firstWhere(
                (fav) => fav['item_type'] == 'property' && fav['item_id'] == widget.property.id,
            orElse: () => null,
          );
        } else if (favoritesData['data'] is List) {
          favoriteEntry = (favoritesData['data'] as List).firstWhere(
                (fav) => fav['item_type'] == 'property' && fav['item_id'] == widget.property.id,
            orElse: () => null,
          );
        }

        if (favoriteEntry == null) {
          print('Favorite not found for this property');
          return false;
        }

        final favoriteId = favoriteEntry['id'];

        // Now delete using the favorite ID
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
      print('Error in deletefavorite: $e');
      return false;
    }
  }











  List<Widget> _buildIndicator() {
    if (widget.property.images.length <= 1) return [];

    return List.generate(
      widget.property.images.length,
          (index) => Container(
        width: 10,
        height: 10,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: currentIndex == index
              ? Colors.white
              : Colors.white.withOpacity(0.5),
        ),
      ),
    );
  }

  void _openMap() async {
    LatLng? location;
    bool hasValidCoordinates = false;

    // التحقق من أن الإحداثيات ليست صفرية وليست null
    if (widget.property.lat != null &&
        widget.property.lng != null &&
        widget.property.lat != 0.0 &&
        widget.property.lng != 0.0) {

      location = LatLng(widget.property.lat!, widget.property.lng!);
      hasValidCoordinates = true;
      print('Using valid coordinates: ${widget.property.lat}, ${widget.property.lng}');

    } else if (widget.property.city != null && widget.property.city!.isNotEmpty) {

      print('Coordinates are invalid (0.0, 0.0), using city name: ${widget.property.city}');
      location = await _getCoordinatesFromCity(widget.property.city!);

    }

    if (location != null) {
      print('Opening map with location: $location');
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MapPage(
            initialLocation: location,
            cityName: widget.property.city,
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
  }// دالة مساعدة لتحويل اسم المدينة إلى إحداثيات

  Future<LatLng?> _getCoordinatesFromCity(String cityName) async {
    try {
      print('Getting coordinates for city: $cityName');

      // إضافة الدولة لتحسين دقة النتائج
      String searchQuery = '$cityName, Syria';

      List<Location> locations = await locationFromAddress(searchQuery);

      if (locations.isNotEmpty) {
        LatLng result = LatLng(locations.first.latitude, locations.first.longitude);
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



  void _next() {
    if (widget.property.images.length <= 1) return;
    setState(() {
      currentIndex = (currentIndex + 1) % widget.property.images.length;
    });
  }

  void _prev() {
    if (widget.property.images.length <= 1) return;
    setState(() {
      currentIndex = (currentIndex - 1) % widget.property.images.length;
    });
  }

  ThemeController themeController = Get.find();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // الجزء العلوي مع عرض الصور (مشابه لصفحة السيارات)
              TopMenuAndShowcaseProperty(
                property: widget.property,
                currentIndex: currentIndex,
                onNext: _next,
                onPrev: _prev,
                indicators: _buildIndicator(),
                propertyRating: _propertyRating,
              ),
              SizedBox(height: 20),
              // مواصفات العقار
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
                                  itemType: "property",
                                  itemId: widget.property.id.toString(),
                                  ownerId: widget.property.ownerId.toString(),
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
                            await favoriteManager.togglePropertyFavorite(
                                widget.property.id!, widget.property);
                            setState(() {});
                          },
                          icon: Obx(() {
                            final favoriteManager = FavoriteManager.instance;
                            final isFavorite =
                            favoriteManager.isPropertyFavorite(widget.property.id!);
                            return Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorite ? Colors.red : Colors.grey,
                              size: 28,
                            );
                          }),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // معلومات إضافية عن العقار
              Container(
                margin: EdgeInsets.fromLTRB(20, 15, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.property.title!,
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
                              "${widget.property.city!}  /  ${widget.property.address!}",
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
                          widget.property.price!,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          " / day",
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 15),
                    Text(
                      widget.property.description!,
                      style: theme.textTheme.bodyLarge,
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
                    onPressed: _isLoading ? null : book_property,
                    child: _isLoading
                        ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : Text(
                      "Book Now".tr,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10),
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
            ],
          ),
        ),
      ),
    );
  }

// باقي الدوال تبقى كما هي (openMap, getCoordinatesFromCity, etc.)
// ... [باقي الدوال تبقى كما هي] ...
}

// مكون جديد لعرض الصور والمعلومات العلوية (مشابه لصفحة السيارات)
class TopMenuAndShowcaseProperty extends StatefulWidget {
  final Property property;
  final int currentIndex;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final List<Widget> indicators;
  final double propertyRating;

  const TopMenuAndShowcaseProperty({
    Key? key,
    required this.property,
    required this.currentIndex,
    required this.onNext,
    required this.onPrev,
    required this.indicators,
    required this.propertyRating,
  }) : super(key: key);

  @override
  _TopMenuAndShowcasePropertyState createState() =>
      _TopMenuAndShowcasePropertyState();
}

class _TopMenuAndShowcasePropertyState
    extends State<TopMenuAndShowcaseProperty> {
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
            // صورة العقار مع إمكانية السحب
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
                  widget.property.images[widget.currentIndex],
                  width: 300,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.error, color: Colors.white),
                ),
              ),
            ),
            // المؤشرات
            if (widget.property.images.length > 1)

            // المعلومات العلوية
            Positioned(
              top: 0,
              right: 0,
              left: 0,
              child: Container(
                margin: EdgeInsets.fromLTRB(15, 0, 18, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // زر الرجوع
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(10),
                      ),
                    ),
                    // معلومات العقار (تم نقلها إلى الطرف الأيسر)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.property.type!,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              widget.property.title!,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // التقييم
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FadeInUp(
                          child: Row(
                            children: [
                              const Icon(Icons.star, color: Colors.deepOrangeAccent),
                              const SizedBox(width: 4),
                              Text(
                                widget.propertyRating.toStringAsFixed(1),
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
            ),          ],
        ),
      ),
    );
  }
}