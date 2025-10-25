import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Token.dart';
import 'dart:convert';
import 'Landloard/Lists_Landloard/Car_item_info.dart';
import 'Landloard/Lists_Landloard/Property_item_info.dart';
import 'Theme/ThemeController.dart';

class RenterNotificationsPage extends StatefulWidget {
  @override
  _RenterNotificationsPageState createState() => _RenterNotificationsPageState();
}

class _RenterNotificationsPageState extends State<RenterNotificationsPage> {
  late Future<NotificationsResponse> futureNotifications;
  final ThemeController themeController = Get.find();

  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    try {
      final token = await Token.getToken();
      if (token != null) {
        final userId = Token.getUserIdFromToken(token);
        setState(() {
          _userId = userId;
          futureNotifications = fetchNotifications();
        });
      } else {
        throw Exception('لم يتم العثور على token');
      }
    } catch (e) {
      print('خطأ في تحميل معرف المستخدم: $e');
    }
  }

  Future<String> getItemName(NotificationData data) async {
    try {
      final token = await Token.getToken();
      if (data.itemType == 'property') {
        final response = await http.get(
          Uri.parse('${Token.baseUrl1}/api/owner/properties/show/${data.itemId}'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        if (response.statusCode == 200) {
          print("Property response: ${response.body}");
          final jsonBody = json.decode(response.body);

          final property = PropertyItemInfo.fromJson(
            jsonBody['data'] ?? jsonBody['property'] ?? jsonBody,
          );

          return property.title;
        }
      } else if (data.itemType == 'vehicle') {
        final response = await http.get(
          Uri.parse('${Token.baseUrl1}/api/owner/vehicles/show/${data.itemId}'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        if (response.statusCode == 200) {
          print("Vehicle response: ${response.body}");
          final jsonBody = json.decode(response.body);

          final car = CarItemInfo.fromJson(
            jsonBody['data'] ?? jsonBody['vehicle'] ?? jsonBody,
          );

          return car.model;
        }
      }
    } catch (e) {
      print('خطأ في جلب اسم العنصر: $e');
    }
    return 'عنصر غير معروف';
  }

  Future<NotificationsResponse> fetchNotifications() async {
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer ${await Token.getToken()}',
    };

    final response = await http.get(
      Uri.parse('${Token.baseUrl1}/api/renter/notifications'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return NotificationsResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception('فشل في تحميل الإشعارات: ${response.statusCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Notifications".tr),
        centerTitle: true,
      ),
      body: _userId == null
          ? Center(child: CircularProgressIndicator())
          : FutureBuilder<NotificationsResponse>(
        future: futureNotifications,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            if (snapshot.data!.notifications.isEmpty) {
              return Center(
                child: Text('No Notification'.tr),
              );
            }
            return ListView.builder(
              itemCount: snapshot.data!.notifications.length,
              itemBuilder: (context, index) {
                final notification = snapshot.data!.notifications[index];
                return NotificationCard(
                  notification: notification,
                  getItemName: getItemName,
                );
              },
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('خطأ: ${snapshot.error}'),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        futureNotifications = fetchNotifications();
                      });
                    },
                    child: Text('try Again '),
                  ),
                ],
              ),
            );
          }
          return Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}

class NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final Future<String> Function(NotificationData) getItemName;

  const NotificationCard({
    Key? key,
    required this.notification,
    required this.getItemName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.all(8.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getNotificationColor(notification.data.message),
          child: Icon(
            _getNotificationIcon(notification.data.message),
            color: Colors.white,
          ),
        ),
        title: Text(
          _getNotificationTitle(notification.data.message),
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              notification.data.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4),
            Text(
              '${_formatDate(notification.createdAt)}',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => FutureBuilder<String>(
              future: getItemName(notification.data),
              builder: (context, snapshot) {
                final itemName = snapshot.hasData ? snapshot.data! : 'جاري التحميل...';

                return Dialog(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.9,
                      maxHeight: MediaQuery.of(context).size.height * 0.6,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Details Notification'.tr,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Divider(height: 1),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(16.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDetailRow(
                                  label: "content".tr,
                                  value: notification.data.message,
                                  isMessage: true,
                                ),

                                SizedBox(height: 12),
                                _buildDetailRow(
                                  label: "itemType".tr,
                                  value: notification.data.itemType == 'property'
                                      ? 'property'
                                      : 'vehicle',
                                ),
                                SizedBox(height: 12),
                                _buildDetailRow(
                                  label: "Date".tr,
                                  value: '${_formatDate(notification.createdAt)}',
                                ),
                              ],
                            ),
                          ),
                        ),
                        Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text('close', style: TextStyle(color: Colors.deepOrangeAccent, fontWeight: FontWeight.bold)),
                          ),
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

  Widget _buildDetailRow({required String label, required String value, bool isMessage = false}) {
    final ThemeController themeController = Get.find();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$label:",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: themeController.isDarkMode.value
                    ? Colors.blueGrey[800]
                        : Colors.grey[500],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: isMessage ? 14 : 13,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Color _getNotificationColor(String message) {
    if (message.contains('قبول') || message.contains('مقبول') || message.contains('approved')) {
      return Colors.green;
    } else if (message.contains('رفض') || message.contains('مرفوض') || message.contains('rejected')) {
      return Colors.red;
    } else if (message.contains('تذكير') || message.contains('reminder')) {
      return Colors.blue;
    } else {
      return Colors.deepOrangeAccent;
    }
  }

  IconData _getNotificationIcon(String message) {
    if (message.contains('قبول') || message.contains('مقبول') || message.contains('approved')) {
      return Icons.check_circle;
    } else if (message.contains('رفض') || message.contains('مرفوض') || message.contains('rejected')) {
      return Icons.cancel;
    } else if (message.contains('تذكير') || message.contains('reminder')) {
      return Icons.notifications;
    } else {
      return Icons.notification_important;
    }
  }

  String _getNotificationTitle(String message) {
    if (message.contains('قبول') || message.contains('مقبول') || message.contains('approved')) {
      return 'قبول الحجز';
    } else if (message.contains('رفض') || message.contains('مرفوض') || message.contains('rejected')) {
      return 'رفض الحجز';
    } else if (message.contains('تذكير') || message.contains('reminder')) {
      return 'تذكير بالحجز';
    } else {
      return 'إشعار جديد';
    }
  }
}

class NotificationsResponse {
  final List<AppNotification> notifications;

  NotificationsResponse({required this.notifications});

  factory NotificationsResponse.fromJson(Map<String, dynamic> json) {
    var notificationsList = json['notifications'] as List;
    List<AppNotification> notifications = notificationsList
        .map((notificationJson) => AppNotification.fromJson(notificationJson))
        .toList();

    return NotificationsResponse(notifications: notifications);
  }
}

class AppNotification {
  final String id;
  final String type;
  final String notifiableType;
  final int notifiableId;
  final NotificationData data;
  final DateTime? readAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  AppNotification({
    required this.id,
    required this.type,
    required this.notifiableType,
    required this.notifiableId,
    required this.data,
    required this.readAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'],
      type: json['type'],
      notifiableType: json['notifiable_type'],
      notifiableId: json['notifiable_id'],
      data: NotificationData.fromJson(json['data']),
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }
}

class NotificationData {
  final int bookingId;
  final String message;
  final String itemType;
  final int itemId;
  final int renterId;

  NotificationData({
    required this.bookingId,
    required this.message,
    required this.itemType,
    required this.itemId,
    required this.renterId,
  });

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      bookingId: json['booking_id'],
      message: json['message'],
      itemType: json['item_type'],
      itemId: json['item_id'],
      renterId: json['renter_id'],
    );
  }
}
