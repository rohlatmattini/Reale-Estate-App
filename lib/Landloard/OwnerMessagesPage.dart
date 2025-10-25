import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Token.dart';
import 'dart:convert';
import 'Lists_Landloard/conversationList.dart';

class OwnerMessagesPage extends StatefulWidget {
  @override
  _OwnerMessagesPageState createState() => _OwnerMessagesPageState();
}

class _OwnerMessagesPageState extends State<OwnerMessagesPage> {
  late Future<ConversationList> futureConversationList;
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
          futureConversationList = fetchMessages(userId);
        });
      } else {
        throw Exception('لم يتم العثور على token');
      }
    } catch (e) {
      print('خطأ في تحميل معرف المستخدم: $e');
      // يمكنك التعامل مع الخطأ هنا، مثل عرض رسالة للمستخدم
    }
  }

  Future<ConversationList> fetchMessages(String ownerId) async {
    var headers = {
      'Accept': 'application/json',
      'Authorization': 'bearer ${await Token.getToken()}',
      'Content-Type': 'application/json',
    };

    final response = await http.get(
      Uri.parse('${Token.baseUrl1}/api/messages/owner/$ownerId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return ConversationList.fromJson(json.decode(response.body));
    } else {
      throw Exception('فشل في تحميل الرسائل: ${response.statusCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Incoming Messages'.tr),
        centerTitle: true,
      ),
      body: _userId == null
          ? Center(child: CircularProgressIndicator())
          : FutureBuilder<ConversationList>(
        future: futureConversationList,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            if (snapshot.data!.messages.isEmpty) {
              return Center(
                child: Text('No messages'.tr),
              );
            }
            return ListView.builder(
              itemCount: snapshot.data!.messages.length,
              itemBuilder: (context, index) {
                final message = snapshot.data!.messages[index];
                return MessageCard(message: message);
              },
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: ${snapshot.error}'),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        futureConversationList = fetchMessages(_userId!);
                      });
                    },
                    child: Text('Try Again'.tr),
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

class MessageCard extends StatelessWidget {
  final Message message;

  const MessageCard({Key? key, required this.message}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.all(8.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepOrangeAccent,
          child: Text(
            message.fromUser?.name?.substring(0, 1) ?? '?',
            style: TextStyle(color: Colors.white),
          ),
        ),
        title: Text(
          message.fromUser?.name ?? 'Unknown',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.message ?? 'No content',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4),
            Text(
              message.createdAt != null
                  ? '${_formatDate(message.createdAt!)}'
                  : 'Unknown date',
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
                        'Message Details'.tr,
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
                              label: "Sender".tr,
                              value: message.fromUser?.name ?? 'Unknown',
                            ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "Email",
                              value: message.fromUser?.email ?? 'Unknown',
                            ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "Message".tr,
                              value: message.message ?? 'No content',
                              isMessage: true,
                            ),
                            SizedBox(height: 12),
                            _buildDetailRow(
                              label: "Date".tr,
                              value: message.createdAt != null
                                  ? _formatDate(message.createdAt!)
                                  : 'Unknown date',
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
                        child: Text('Close'.tr, style: TextStyle(color: Colors.deepOrangeAccent,fontWeight: FontWeight.bold),),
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
}

class ConversationList {
  ConversationList({
    required this.ownerId,
    required this.messages,
  });

  final String? ownerId;
  final List<Message> messages;

  factory ConversationList.fromJson(Map<String, dynamic> json) {
    return ConversationList(
      ownerId: json["owner_id"],
      messages: json["messages"] == null
          ? []
          : List<Message>.from(json["messages"]!.map((x) => Message.fromJson(x))),
    );
  }
}