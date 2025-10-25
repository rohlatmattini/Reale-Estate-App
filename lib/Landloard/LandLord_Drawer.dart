import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Fvourite/Favourit.dart';
import 'package:real_estate/HomePage.dart';
import 'package:real_estate/Landloard/AddListingPage.dart';
import 'package:real_estate/Landloard/LandLord_HomePage.dart';
import 'package:real_estate/Landloard/OwnerMessagesPage.dart';
import 'package:real_estate/Landloard/OwnerNotificationsPage.dart';
import 'package:real_estate/login.dart';
import 'package:real_estate/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:real_estate/Theme/ThemeController.dart';
import '../Fvourite/DataController.dart';
import '../Lists/UserInfo.dart';
import '../Setting.dart';
import '../Token.dart';
import 'Booking_Page.dart';
import 'EditProfilePage.dart';

class LandlordDrawer extends StatefulWidget {
  @override
  State<LandlordDrawer> createState() => _LandlordDrawerState();
}

class _LandlordDrawerState extends State<LandlordDrawer> {
  UserInfo? userInfo;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final token = await Token.getToken();
    if (token == null) {
      Get.offAll(() => Login());
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        setState(() {
          userInfo = UserInfo.fromJson(json.decode(response.body));
          isLoading = false;
        });
      } else if (response.statusCode == 401) {
        await Token.clearToken();
        Get.offAll(() => Login());
      }
    } catch (e) {
      print('Error loading user info: $e');
    }
  }

  Future<void> _logout() async {
    try {
      final token = await Token.getToken();
      if (token == null) {
        await _clearAndRedirect();
        return;
      }

      var headers = {
        'Authorization': 'Bearer $token'
      };
      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/logout'));
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        await _clearAndRedirect();
      } else {
        print('Failed to logout: ${response.reasonPhrase}');
        await _clearAndRedirect();
      }
    } catch (e) {
      print('Logout error: $e');
      await _clearAndRedirect();
    }
  }

  Future<void> _clearAndRedirect() async {
    final SharedPreferences pref = await SharedPreferences.getInstance();
    await pref.clear();
    await Token.clearToken();
    Get.offAll(() => Welcome());
  }

  final ThemeController themeController = Get.find();
  final DataController dataController = Get.find();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: themeController.isDarkMode.value
          ? Colors.blueGrey[800]
          : Colors.grey[500],
      child: Padding(
        padding: EdgeInsets.only(left: 10, right: 10, top: 100),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      leading: Icon(Icons.person, color:  Colors.deepOrangeAccent),
                      title: Text(
                        userInfo?.name ?? "Loading...",
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge!.color,
                          fontSize: 20,
                        ),
                      ),
                      subtitle: Text(
                        userInfo?.email ?? "Loading...",
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge!.color,
                          fontSize: 15,
                        ),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.edit, color:  Colors.deepOrangeAccent),
                        onPressed: userInfo == null
                            ? null
                            : () async {
                          // فتح صفحة تعديل
                          bool? updated = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditProfilePage(
                                name: userInfo!.name.toString(),
                                phone: userInfo!.phone ?? '',
                              ),
                            ),
                          );
                          if (updated == true) {
                            _loadUserInfo(); // إعادة تحميل البيانات بعد التعديل
                          }
                        },
                      ),
                    ),
                  ),

                ),
              ],
            ),

            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      tileColor: Colors.transparent,
                      leading: Icon(Icons.home, color: Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (context) => Landlord_Homepage()),
                                (Route<dynamic> route) => false,
                          );
                        },
                        child: Text(
                          "Home".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      tileColor: Colors.transparent,
                      leading: Icon(Icons.add, color: Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => AddListingPage()),
                          );
                        },
                        child: Text(
                          "Add Listing".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      tileColor: Colors.transparent,
                      leading: Icon(Icons.settings, color:Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => Setting()),
                          );
                        },
                        child: Text(
                          "Settings".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: (){
                      Navigator.of(context).push(MaterialPageRoute(builder:(context)=>BookingPage()));
                    },
                    child: Card(
                      child: ListTile(
                        tileColor: Colors.transparent,
                        leading: Icon(Icons.book, color: Colors.deepOrangeAccent),
                        title: Text(
                          "Booking".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15), textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: (){
                     Navigator.of(context).push(MaterialPageRoute(builder:(context)=>OwnerMessagesPage()));
                    },
                    child: Card(
                      child: ListTile(
                        tileColor: Colors.transparent,
                        leading: Icon(Icons.message, color: Colors.deepOrangeAccent),
                        title: Text(
                          "conversations".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15), textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: (){
                      Navigator.of(context).push(MaterialPageRoute(builder:(context)=>OwnerNotificationsPage()));
                    },
                    child: Card(
                      child: ListTile(
                        tileColor: Colors.transparent,
                        leading: Icon(Icons.notification_add, color: Colors.deepOrangeAccent),
                        title: Text(
                          "notifications".tr,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge!.color,
                              fontSize: 15), textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Row(
              children: [
                Expanded(
                  child: Card(
                    child: ListTile(
                      tileColor: Colors.transparent,
                      leading: Icon(Icons.logout_sharp, color: Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: _logout,
                        child: Text(
                          "Logout".tr,
                          style: TextStyle(color:  Colors.deepOrangeAccent, fontSize: 15),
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
    );
  }
}