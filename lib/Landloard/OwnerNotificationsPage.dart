import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Token.dart';
import 'dart:convert';

class OwnerNotificationsPage extends StatefulWidget {
  @override
  _OwnerNotificationsPageState createState() => _OwnerNotificationsPageState();
}

class _OwnerNotificationsPageState extends State<OwnerNotificationsPage> {
  late Future<NotificationList> futureNotificationList;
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
          futureNotificationList = fetchNotifications();
        });
      } else {
        throw Exception('لم يتم العثور على token');
      }
    } catch (e) {
      print('خطأ في تحميل معرف المستخدم: $e');
    }
  }

  Future<NotificationList> fetchNotifications() async {
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer ${await Token.getToken()}',
      'Content-Type': 'text/plain'
    };

    var request = http.Request('GET', Uri.parse('${Token.baseUrl1}/api/owner/notifications'));
    request.body = '''{"status": "approved"}''';
    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      final responseString = await response.stream.bytesToString();
      return NotificationList.fromJson(json.decode(responseString));
    } else {
      throw Exception('فشل في تحميل الإشعارات: ${response.statusCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('الإشعارات'.tr),
        centerTitle: true,
      ),
      body: _userId == null
          ? Center(child: CircularProgressIndicator())
          : FutureBuilder<NotificationList>(
        future: futureNotificationList,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            if (snapshot.data!.notifications.isEmpty) {
              return Center(
                child: Text('لا توجد إشعارات'.tr),
              );
            }
            return ListView.builder(
              itemCount: snapshot.data!.notifications.length,
              itemBuilder: (context, index) {
                final notification = snapshot.data!.notifications[index];
                return NotificationCard(notification: notification);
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
                        futureNotificationList = fetchNotifications();
                      });
                    },
                    child: Text('حاول مرة أخرى'.tr),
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
  final NotificationModel notification;

  const NotificationCard({Key? key, required this.notification}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.all(8.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getNotificationColor(notification.type),
          child: Icon(
            _getNotificationIcon(notification.type),
            color: Colors.white,
          ),
        ),
        title: Text(
          notification.data.title ?? 'بدون عنوان',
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
            builder: (context) => Dialog(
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
                        'تفاصيل الإشعار'.tr,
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
                            // _buildDetailRow(
                            //   label: "النوع".tr,
                            //   value: _getNotificationTypeText(notification.type),
                            // ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "العنوان",
                              value: notification.data.title ?? 'بدون عنوان',
                            ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "المحتوى".tr,
                              value: notification.data.message,
                              isMessage: true,
                            ),
                            SizedBox(height: 12),
                            if (notification.data.bookingId != null)
                              _buildDetailRow(
                                label: "رقم الحجز".tr,
                                value: notification.data.bookingId.toString(),
                              ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "التاريخ".tr,
                              value: '${_formatDate(notification.createdAt)}',
                            ),
                            // SizedBox(height: 12),
                            // _buildDetailRow(
                            //   label: "حالة القراءة".tr,
                            //   value: notification.readAt != null ? 'مقروء' : 'غير مقروء',
                            // ),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text('إغلاق'.tr,
                            style: TextStyle(color: Colors.deepOrangeAccent, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow({required String label, required String value, bool isMessage = false}) {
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
            color: Colors.grey[100],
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

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'reservation':
        return Colors.blue;
      case 'payment':
        return Colors.green;
      case 'maintenance':
        return Colors.orange;
      case 'alert':
        return Colors.red;
      default:
        return Colors.deepOrangeAccent;
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'reservation':
        return Icons.calendar_today;
      case 'payment':
        return Icons.payment;
      case 'maintenance':
        return Icons.build;
      case 'alert':
        return Icons.warning;
      default:
        return Icons.notifications;
    }
  }

  String _getNotificationTypeText(String type) {
    switch (type) {
      case 'reservation':
        return 'حجز';
      case 'payment':
        return 'دفع';
      case 'maintenance':
        return 'صيانة';
      case 'alert':
        return 'تنبيه';
      default:
        return 'عام';
    }
  }
}

class NotificationList {
  final List<NotificationModel> notifications;

  NotificationList({required this.notifications});

  factory NotificationList.fromJson(Map<String, dynamic> json) {
    var notificationsJson = json['notifications'] as List;
    List<NotificationModel> notificationsList = notificationsJson
        .map((i) => NotificationModel.fromJson(i))
        .toList();

    return NotificationList(notifications: notificationsList);
  }
}

class NotificationModel {
  final String id;
  final String type;
  final String notifiableType;
  final int notifiableId;
  final NotificationData data;
  final DateTime? readAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  NotificationModel({
    required this.id,
    required this.type,
    required this.notifiableType,
    required this.notifiableId,
    required this.data,
    required this.readAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      notifiableType: json['notifiable_type'] ?? '',
      notifiableId: json['notifiable_id'] ?? 0,
      data: NotificationData.fromJson(
          // json['data'] is String
          // ? json.decode(json['data'])
          // :
          json['data'] ?? {}),
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }
}

class NotificationData {
  final String? title;
  final String message;
  final int? bookingId;
  final String? itemType;
  final int? itemId;
  final int? renterId;

  NotificationData({
    this.title,
    required this.message,
    this.bookingId,
    this.itemType,
    this.itemId,
    this.renterId,
  });

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      title: json['title'],
      message: json['message'] ?? '',
      bookingId: json['booking_id'],
      itemType: json['item_type'],
      itemId: json['item_id'],
      renterId: json['renter_id'],
    );
  }
}