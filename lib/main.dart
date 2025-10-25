import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:real_estate/HomePage.dart';
import 'package:real_estate/Landloard/LandLord_HomePage.dart';
import 'package:real_estate/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'Fvourite/DataController.dart';
import 'Fvourite/favourit_Manager.dart';
import 'Locale/Locale.dart';
import 'Locale/Locale_Controller.dart';
import 'package:real_estate/Theme/ThemeController.dart';

import 'Token.dart';
import 'login.dart';

SharedPreferences? sharedpref;

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); //sharedpreferences

  // await Firebase.initializeApp();
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: "AIzaSyDTybUgzFzlUWDbJoJFccX78iFH0_DKSEQ",
      // من api_key.current_key
      appId: "1:700846485954:android:d134ffef5d220111dfa65b",
      // من mobilesdk_app_id
      messagingSenderId: "700846485954",
      // من project_number
      projectId: "realestate-9f4d9",
      // من project_id
      storageBucket:
          "realestate-9f4d9.firebasestorage.app", // من storage_bucket
    ),
  );

  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );

  sharedpref = await SharedPreferences.getInstance(); //sharedpreferences
  Get.put(ThemeController());
  Get.put(DataController())..loadData();
  Get.put(FavoriteManager());

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  MyLocaleController controller = Get.put(MyLocaleController());

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
        initialBinding: HomeBinding(),
        theme: Get.isDarkMode ? ThemeData.dark() : ThemeData.light(),
        // initialRoute: isLoggedIn ? '/party_type' : '/welcome',
        // locale: Get.deviceLocale,
        locale: controller.initialLocale,
        translations: MyLocale(),
        home: SplashScreen(),
        routes: {
          '/login': (context) => Login(),
          '/home': (context) => HomePage(),
          // getPages: [
          //   GetPage(name: "/", page: () => Welcome()),
          //   // GetPage(name: '/party_type', page: () => Party_Type()),
          //
          //   // isLoggedIn ? Party_Type() : Welcome()
          // ],
          // debugShowCheckedModeBanner: false,
          // home: Welcome()
        });
  }
}

class HomeBinding implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => DataController());
  }
}

Future<Map<String, dynamic>?> getUserInfo(String token) async {
  try {
    final response = await http.get(
      Uri.parse('http://10.0.2.2:8000/api/me'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    return null;
  } catch (e) {
    print('Error getting user info: $e');
    return null;
  }
}

class SplashScreen extends StatefulWidget {
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkLoginAndRedirect();
  }


  Future<void> _checkLoginAndRedirect() async {
    SharedPreferences pref = await SharedPreferences.getInstance();
    bool isRememberMe = pref.getBool('isRememberMe') ?? false;
    String? email = pref.getString("email");
    String? password = pref.getString("password");

    if (isRememberMe && email != null && password != null) {
      try {
        final response = await http.post(
          Uri.parse('http://10.0.2.2:8000/api/login?email=$email&password=$password'),
          headers: {'Accept': 'application/json'},
        );

        if (response.statusCode == 200) {
          final jsonResponse = json.decode(response.body);
          final token = jsonResponse['token'];
          await Token.storeToken(token);
          final userInfo = await AuthService().getUserInfo(token);
          if (userInfo != null) {
            if (userInfo['type'] == 'owner') {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Landlord_Homepage()));
            } else {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomePage()));
            }
          }
        } else {
          await _clearCredentialsAndRedirect(pref);
        }
      } catch (e) {
        print('Auto-login error: $e');
        _redirectToLogin();
      }
    } else {
      _redirectToLogin();
    }
  }
  Future<void> _clearCredentialsAndRedirect(SharedPreferences pref) async {
    await pref.remove('email');
    await pref.remove('password');
    await pref.setBool('isRememberMe', false);
    _redirectToLogin();
  }

  void _redirectToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => Welcome()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
