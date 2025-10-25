// import statements
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Landloard/LandLord_Drawer.dart';
import '../Drawer.dart';
import '../Theme/ThemeController.dart';
import '../Token.dart';
import 'Lists_Landloard/Booking_List.dart';
import 'Lists_Landloard/Car_item_info.dart';
import 'Lists_Landloard/Property_item_info.dart';

class BookingPage extends StatefulWidget {
  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final ThemeController themeController = Get.find();
  late Future<BookingList> futureBookings;

  Status selectedStatus = Status.PENDING;

  @override
  void initState() {
    super.initState();
    futureBookings = fetchBookings();
  }
  Future<BookingList> fetchBookings() async {
    final token = await Token.getToken();
    if (token == null) throw Exception('No authentication token found');

    var headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };

    var request = http.Request('GET', Uri.parse('${Token.baseUrl1}/api/owner/bookings'));
    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      final responseString = await response.stream.bytesToString();
      print(responseString);
      return BookingList.fromJson(json.decode(responseString));
    } else {
      throw Exception('Failed to load bookings: ${response.reasonPhrase}');
    }
  }
  Future<PropertyItemInfo?> fetchPropertyById(int id) async {
    final token = await Token.getToken();
    final response = await http.get(
      Uri.parse('${Token.baseUrl1}/api/owner/properties/show/$id'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return PropertyItemInfo.fromJson(json.decode(response.body));
    }
    return null;
  }

  Future<CarItemInfo?> fetchCarById(int id) async {
    final token = await Token.getToken();
    final response = await http.get(
      Uri.parse('${Token.baseUrl1}/api/owner/vehicles/show/$id'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return CarItemInfo.fromJson(json.decode(response.body));
    }
    return null;
  }

  Future<void> sendNotification(int renterId, String message) async {
    final token = await Token.getToken();
    await http.post(
      Uri.parse('${Token.baseUrl1}/api/owner/send-notification'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'renter_id': renterId, 'message': message}),
    );
  }



  Future<void> respondToBooking(int bookingId, int renterId, String status) async {
    final token = await Token.getToken();
    if (token == null) throw Exception('No token found');

    try {
      final response = await http.put(
        Uri.parse('${Token.baseUrl1}/api/owner/respondToBooking/$bookingId'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({"status": status}),
      );

      if (response.statusCode == 200) {
        // نجاح ✅
        await _sendRenterNotification(bookingId, renterId, status);

        Get.snackbar(
          'Success'.tr,
          'Booking $status successfully'.tr,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );

        // نعيد تحميل اللستة بعد الموافقة أو الرفض
        setState(() {
          futureBookings = fetchBookings();
        });

      } else {
        // رفض من الباك ❌
        String errorMessage;
        try {
          final decoded = json.decode(response.body);
          errorMessage = decoded['message'] ?? 'Failed to update booking status';
        } catch (_) {
          errorMessage = response.reasonPhrase ?? 'Failed to update booking status';
        }

        // نعرض رسالة الرفض
        Get.snackbar(
          'Error'.tr,
          errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );

        // نغير حالة الحجز محليًا إلى مرفوض
        setState(() {
          futureBookings = fetchBookings();
        });
      }
    } catch (e) {
      print("❌ Exception in respondToBooking: $e");
      Get.snackbar(
        'Error'.tr,
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _sendRenterNotification(int bookingId, int renterId, String status) async {
    final token = await Token.getToken();
    if (token == null) throw Exception('No token found');

    final message = status == 'approved'
        ? 'تمت الموافقة على حجزك #$bookingId'
        : 'تم رفض حجزك #$bookingId';

    await http.post(
      Uri.parse('${Token.baseUrl1}/api/owner/notifications'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'notifiable_id': renterId,
        'notifiable_type': 'App\\Models\\User',
        'type': 'App\\Notifications\\BookingStatusNotification',
        'data': {
          'message': message,
          'booking_id': bookingId,
          'status': status,
          'renter_id': renterId,
          'notification_type': 'booking_status'
        }
      }),
    );
  }

  Future<void> sendNotificationToRenter(int renterId, int bookingId, String status) async {
    final token = await Token.getToken();

    String message = status == 'approved'
        ? 'تمت الموافقة على طلب الحجز #$bookingId'
        : 'تم رفض طلب الحجز #$bookingId';

    var headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    var request = http.Request(
        'POST',
        Uri.parse('${Token.baseUrl1}/api/owner/send-notification')
    );

    request.body = json.encode({
      'renter_id': renterId,
      'message': message,
      'booking_id': bookingId,
    });
    request.headers.addAll(headers);

    await request.send();
  }


  Future<void> updatePropertyStatus(int propertyId, String newStatus) async {
    final token = await Token.getToken();
    await http.put(
      Uri.parse('${Token.baseUrl1}/api/owner/properties/update/$propertyId'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'status': newStatus}),
    );
  }

  String getStatusText(Status status) {
    switch (status) {
      case Status.PENDING:
        return 'Pending'.tr;
      case Status.APPROVED:
        return 'Approved'.tr;
      case Status.REJECTED:
        return 'Rejected'.tr;
      case Status.ALL:
        return 'All'.tr;
    }
  }

  Color getStatusColor(Status status) {
    switch (status) {
      case Status.PENDING:
        return Colors.orange;
      case Status.APPROVED:
        return Colors.green;
      case Status.REJECTED:
        return Colors.red;
      case Status.ALL:
        return Colors.blueGrey;
    }
  }

  String getItemTypeText(ItemType itemType) {
    switch (itemType) {
      case ItemType.VEHICLE:
        return 'Vehicle'.tr;
      case ItemType.PROPERTY:
        return 'Property'.tr;
      default:
        return itemType.toString().split('.').last;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
      themeController.isDarkMode.value ? Colors.grey[800] : Colors.grey[200],
      appBar: AppBar(
        title: Text('My Bookings'.tr),
        backgroundColor:
        themeController.isDarkMode.value ? Colors.grey[900] : Colors.grey[700],
        actions: [
          PopupMenuButton<Status>(
            icon: Icon(Icons.filter_list),
            onSelected: (Status status) {
              setState(() {
                selectedStatus = status;
              });
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(value: Status.ALL, child: Text('All'.tr)),
              PopupMenuItem(value: Status.PENDING, child: Text('Pending'.tr)),
              PopupMenuItem(value: Status.APPROVED, child: Text('Approved'.tr)),
              PopupMenuItem(value: Status.REJECTED, child: Text('Rejected'.tr)),
            ],
          ),
        ],
      ),
      drawer: LandlordDrawer(),
      body: FutureBuilder<BookingList>(
        future: futureBookings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('Error: ${snapshot.error}'.tr));
          if (!snapshot.hasData || snapshot.data!.bookings.isEmpty)
            return Center(child: Text('No bookings found'.tr));

          final filteredBookings = selectedStatus == Status.ALL
              ? snapshot.data!.bookings
              : snapshot.data!.bookings
              .where((b) => statusValues.reverse[b.status] == statusValues.reverse[selectedStatus])
              .toList();


          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                futureBookings = fetchBookings();
              });
            },
            child: ListView.builder(
              padding: EdgeInsets.all(10),
              itemCount: filteredBookings.length,
              itemBuilder: (context, index) {
                final booking = filteredBookings[index];

                return Card(
                  margin: EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Booking #${booking.id}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Chip(
                              label: Text(getStatusText(booking.status),
                                  style: TextStyle(color: Colors.white)),
                              backgroundColor: getStatusColor(booking.status),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text('Item Type: ${getItemTypeText(booking.itemType)}'),
                        Text('Renter: ${booking.renter.name}'),
                        Text('phone: ${booking.renter.phone}'),
                        Text('From: ${booking.fromDate.toString().split(' ')[0]}'),
                        Text('To: ${booking.toDate.toString().split(' ')[0]}'),
                        SizedBox(height: 10),
                        ExpansionTile(
                          title: Text('Details'.tr),
                          children: [
                            FutureBuilder(
                              future: booking.itemType == ItemType.PROPERTY
                                  ? fetchPropertyById(booking.itemId)
                                  : fetchCarById(booking.itemId),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                } else if (snapshot.hasError || snapshot.data == null) {
                                  return Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Text('❌ Failed to load item details'),
                                  );
                                } else {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
                                    child: booking.itemType == ItemType.PROPERTY
                                        ? buildPropertyInfo(snapshot.data as PropertyItemInfo)
                                        : buildCarInfo(snapshot.data as CarItemInfo),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        if (booking.status == Status.PENDING)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              MaterialButton(
                                onPressed: () async {
                                  await respondToBooking(
                                      booking.id, booking.renterId, 'approved');
                                  if (booking.itemType == ItemType.PROPERTY) {
                                    await updatePropertyStatus(
                                        booking.itemId, 'booked');
                                  }
                                },
                                color: Colors.green,
                                child: Text('Accept'.tr),
                              ),
                              SizedBox(width: 10),
                              MaterialButton(
                                onPressed: () async {
                                  await respondToBooking(
                                      booking.id, booking.renterId, 'rejected');
                                  if (booking.itemType == ItemType.PROPERTY) {
                                    await updatePropertyStatus(
                                        booking.itemId, 'available');
                                  }
                                },
                                color: Colors.red,
                                child: Text('Reject'.tr),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget buildPropertyInfo(PropertyItemInfo property) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('🏠 Title: ${property.title}', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 5),
        Text('📍 City: ${property.city}'),
        Text('💵 Price: ${property.price}'),
        //  Text('📌 Status: ${property.status}'),
        if (property.type != null) Text('🏷 Type: ${property.type}'),
        if (property.description != null) ...[
          SizedBox(height: 8),
          Text('📝 Description:', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(property.description!),
        ],
      ],
    );
  }

  Widget buildCarInfo(CarItemInfo car) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('🚗 Brand: ${car.brand}', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 5),
        Text('🚘 Model: ${car.model}'),
        Text('📍 City: ${car.city}'),
        Text('💵 Price: ${car.price}'),
        //  Text('📌 Status: ${car.status}'),
        // if (car.description != null) ...[
        //   SizedBox(height: 8),
        //   Text('📝 Description:', style: TextStyle(fontWeight: FontWeight.bold)),
        //   Text(car.description!),
        // ],
      ],
    );
  }
}