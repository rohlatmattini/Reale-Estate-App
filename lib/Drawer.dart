import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:real_estate/Fvourite/Favourit.dart';
import 'package:real_estate/HomePage.dart';
import 'package:real_estate/RenterNotification.dart';
import 'package:real_estate/Token.dart';
import 'package:real_estate/login.dart';
import 'package:real_estate/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';


import 'package:real_estate/Theme/ThemeController.dart';

import 'Fvourite/DataController.dart';
import 'Fvourite/FavoritesRepository.dart';
import 'Landloard/EditProfilePage.dart';
import 'Lists/UserInfo.dart';
import 'Setting.dart';
import 'config/NotificationModel.dart';


class MyDrawer extends StatefulWidget {
  State<MyDrawer> createState() => MyDrawer1();
}

class MyDrawer1 extends State<MyDrawer> {
  UserInfo? userInfo;
  bool isLoading = true;


  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {

    final token = await Token.getToken();
    if (token == null) return;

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
      }
    } catch (e) {
      print('Error loading user info: $e');
    }
  }
  Post_Logout() async {
    try {
      var headers = {
        'Authorization': 'Bearer ${await Token.getToken()}'
      };
      var request = http.Request('POST', Uri.parse('${Token.baseUrl1}/api/logout'));
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {

        await FavoritesRepository().clearFavorites();
        await Token.clearToken();

        SharedPreferences pref = await SharedPreferences.getInstance();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => Welcome()),
              (route) => false,
        );
      } else {
        print('Failed to logout: ${response.reasonPhrase}');
      }
    } catch (e) {
      print('Error during logout: $e');
    }
  }

  final ThemeController themeController = Get.find();
  final DataController dataController = Get.find();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: themeController.isDarkMode.value
        ? Colors.blueGrey[800]
            : Colors.grey[500],
        child:Padding(
        padding: EdgeInsets.only(left: 10, right: 10, top: 100),
        child: Column(
          children: [


            Row(
              children: [
                Expanded(
                  child:Card(
                    child: ListTile(
                      leading: Icon(Icons.person, color: Colors.deepOrangeAccent),
                      title: Text(
                        userInfo?.name ?? "Loading...",
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge!.color,
                          fontSize: 25,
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
                            _loadUserInfo();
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
                            MaterialPageRoute(builder: (context) => HomePage()),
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
                      leading: Icon(Icons.favorite_outlined, color:Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: ()  {
                          // final favProperties = await FavoritesRepository()
                          //     .getFavoriteProperties(dataController.properties);
                          // final favCars = await FavoritesRepository()
                          //     .getFavoriteCars(dataController.cars);

                          Get.to(() => FavouriteScreen());
                        },
                        child: Text(
                          "favourite".tr,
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
                      leading: Icon(Icons.notification_add, color: Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: ()  {
                          // final favProperties = await FavoritesRepository()
                          //     .getFavoriteProperties(dataController.properties);
                          // final favCars = await FavoritesRepository()
                          //     .getFavoriteCars(dataController.cars);

                          Get.to(() => RenterNotificationsPage ());
                        },
                        child: Text(
                          "notification".tr,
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
                      leading: Icon(Icons.settings, color:Colors.deepOrangeAccent,),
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
                  child: Card(
                    child: ListTile(
                      tileColor: Colors.transparent,
                      leading: Icon(Icons.logout_sharp,  color: Colors.deepOrangeAccent),
                      title: TextButton(
                        onPressed: () async {
                          await Post_Logout() ;
                        },
                        child: Text(
                            "Logout".tr,
                            style: TextStyle(color:  Colors.deepOrangeAccent, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),

          ],
        ),
      ),
    );
  }
}
