import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_auth/flutter_web_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:real_estate/HomePage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'Landloard/LandLord_HomePage.dart';
import 'Token.dart';

class Login extends StatefulWidget {
  @override
  State<Login> createState() => Login1();
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  static const String googleDefaultPassword = 'google_default_password';
  static const String githubDefaultPassword = 'github_default_password';

  Future signInWithGoogle(BuildContext context) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return;

      final email = googleUser.email;
      final name = googleUser.displayName ?? "Google User";
      final password = googleDefaultPassword;

      final loginResponse = await http.post(
        Uri.parse(
            '${Token.baseUrl1}/api/login?email=$email&password=$password'),
        headers: {'Accept': 'application/json'},
      );

      if (loginResponse.statusCode == 200) {
        final jsonResponse = json.decode(loginResponse.body);
        final token = jsonResponse['token'];
        await Token.storeToken(token);

        final userInfo = await getUserInfo(token);
        if (userInfo != null) {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString("email", email);
          await prefs.setString("name", name);
          await prefs.setString("photo", googleUser.photoUrl ?? "");

          if (userInfo['type'] == 'owner') {
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => Landlord_Homepage()));
          } else {
            Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => HomePage()));
          }
        }
      } else {
        final accountType = await showAccountTypeDialog(context);
        if (accountType == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("يرجى اختيار نوع الحساب لإكمال التسجيل")),
          );
          return;
        }

        // تسجيل حساب جديد
        final registerResponse = await http.post(
          Uri.parse('${Token.baseUrl1}/api/register'),
          headers: {'Accept': 'application/json'},
          body: {
            'name': name,
            'email': email,
            'password': password,
            'password_confirmation': password,
            'type': accountType,
          },
        );

        if (registerResponse.statusCode == 200 ||
            registerResponse.statusCode == 201) {
          final loginResponse = await http.post(
            Uri.parse(
                '${Token.baseUrl1}/api/login?email=$email&password=$password'),
            headers: {'Accept': 'application/json'},
          );

          if (loginResponse.statusCode == 200) {
            final jsonResponse = json.decode(loginResponse.body);
            final token = jsonResponse['token'];
            await Token.storeToken(token);
            final storage = FlutterSecureStorage();
            await storage.write(
                key: 'user_password_hash', value: password.toString());

            final userInfo = await getUserInfo(token);
            if (userInfo != null) {
              SharedPreferences prefs = await SharedPreferences.getInstance();
              await prefs.setString("email", email);
              await prefs.setString("name", name);
              await prefs.setString("photo", googleUser.photoUrl ?? "");

              if (userInfo['type'] == 'owner') {
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => Landlord_Homepage()));
              } else {
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => HomePage()));
              }
            }
          }
        } else {
          print("فشل إنشاء الحساب: ${registerResponse.body}");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("فشل إنشاء الحساب بواسطة Google")),
          );
        }
      }
    } catch (e) {
      print('Google Sign-In Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("حدث خطأ أثناء تسجيل الدخول بـ Google")),
      );
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }


  // Future signInWithGitHub(BuildContext context) async {
  //   try {
  //     final clientId = 'Ov23li4hIVCsfYsuSYeh';
  //     // استبدل com.example.real_estate بـ package name الفعلي لتطبيقك
  //     // final redirectUri = 'com.example.real_estate://auth';
  //     final redirectUri =  'https://realestate-9f4d9.firebaseapp.com/__/auth/handler';
  //     // Generate a random state parameter for security
  //     final state = Random.secure().nextInt(1 << 32).toString();
  //
  //     final result = await FlutterWebAuth.authenticate(
  //       url: "https://github.com/login/oauth/authorize?client_id=$clientId&scope=read:user%20user:email&state=$state&redirect_uri=$redirectUri",
  //       callbackUrlScheme: "com.example.real_estate", // نفس الاسم المستخدم في redirectUri
  //     );
  //
  //     final uri = Uri.parse(result);
  //     final code = uri.queryParameters['code'];
  //     final returnedState = uri.queryParameters['state'];
  //
  //     // Verify state to prevent CSRF attacks
  //     if (code == null || returnedState != state) {
  //       throw Exception('Authentication failed: Invalid state or code');
  //     }
  //
  //     // Exchange code for access token
  //     final tokenResponse = await http.post(
  //       Uri.parse('https://github.com/login/oauth/access_token'),
  //       headers: {
  //         'Accept': 'application/json',
  //         'Content-Type': 'application/json',
  //       },
  //       body: json.encode({
  //         'client_id': clientId,
  //         'client_secret': 'YOUR_GITHUB_CLIENT_SECRET', // استبدل هذا بـ client secret الحقيقي
  //         'code': code,
  //         'redirect_uri': redirectUri,
  //         'state': state,
  //       }),
  //     );
  //
  //     if (tokenResponse.statusCode == 200) {
  //       final tokenData = json.decode(tokenResponse.body);
  //       final accessToken = tokenData['access_token'];
  //
  //       if (accessToken == null) {
  //         throw Exception('Failed to obtain access token');
  //       }
  //
  //       // Get user info from GitHub
  //       final userResponse = await http.get(
  //         Uri.parse('https://api.github.com/user'),
  //         headers: {
  //           'Authorization': 'Bearer $accessToken',
  //           'Accept': 'application/vnd.github.v3+json',
  //         },
  //       );
  //
  //       if (userResponse.statusCode == 200) {
  //         final userData = json.decode(userResponse.body);
  //         final emailResponse = await http.get(
  //           Uri.parse('https://api.github.com/user/emails'),
  //           headers: {
  //             'Authorization': 'Bearer $accessToken',
  //             'Accept': 'application/vnd.github.v3+json',
  //           },
  //         );
  //
  //         String email = '';
  //         if (emailResponse.statusCode == 200) {
  //           final emails = json.decode(emailResponse.body) as List;
  //           final primaryEmail = emails.firstWhere(
  //                 (email) => email['primary'] == true && email['verified'] == true,
  //             orElse: () => emails.firstWhere(
  //                   (email) => email['verified'] == true,
  //               orElse: () => emails.isNotEmpty ? emails[0] : null,
  //             ),
  //           );
  //           email = primaryEmail?['email'] ?? userData['email'] ?? '';
  //         }
  //
  //         final name = userData['name'] ?? userData['login'] ?? 'GitHub User';
  //         final password = githubDefaultPassword;
  //
  //         // Continue with your existing login/registration logic
  //         final loginResponse = await http.post(
  //           Uri.parse('${Token.baseUrl1}/api/login?email=$email&password=$password'),
  //           headers: {'Accept': 'application/json'},
  //         );
  //
  //         if (loginResponse.statusCode == 200) {
  //           final jsonResponse = json.decode(loginResponse.body);
  //           final token = jsonResponse['token'];
  //           await Token.storeToken(token);
  //
  //           final userInfo = await getUserInfo(token);
  //           if (userInfo != null) {
  //             SharedPreferences prefs = await SharedPreferences.getInstance();
  //             await prefs.setString("email", email);
  //             await prefs.setString("name", name);
  //             await prefs.setString("photo", userData['avatar_url'] ?? "");
  //
  //             if (userInfo['type'] == 'owner') {
  //               Get.offAll(() => Landlord_Homepage());
  //             } else {
  //               Get.offAll(() => HomePage());
  //             }
  //           }
  //         } else {
  //           final accountType = await showAccountTypeDialog(context);
  //           if (accountType == null) {
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               SnackBar(content: Text("يرجى اختيار نوع الحساب لإكمال التسجيل")),
  //             );
  //             return;
  //           }
  //
  //           // تسجيل حساب جديد
  //           final registerResponse = await http.post(
  //             Uri.parse('${Token.baseUrl1}/api/register'),
  //             headers: {'Accept': 'application/json'},
  //             body: {
  //               'name': name,
  //               'email': email,
  //               'password': password,
  //               'password_confirmation': password,
  //               'type': accountType,
  //             },
  //           );
  //
  //           if (registerResponse.statusCode == 200 ||
  //               registerResponse.statusCode == 201) {
  //             // تسجيل الدخول بعد التسجيل
  //             final loginResponse = await http.post(
  //               Uri.parse('${Token.baseUrl1}/api/login?email=$email&password=$password'),
  //               headers: {'Accept': 'application/json'},
  //             );
  //
  //             if (loginResponse.statusCode == 200) {
  //               final jsonResponse = json.decode(loginResponse.body);
  //               final token = jsonResponse['token'];
  //               await Token.storeToken(token);
  //               final storage = FlutterSecureStorage();
  //               await storage.write(key: 'user_password_hash', value: password);
  //
  //               final userInfo = await getUserInfo(token);
  //               if (userInfo != null) {
  //                 SharedPreferences prefs = await SharedPreferences.getInstance();
  //                 await prefs.setString("email", email);
  //                 await prefs.setString("name", name);
  //                 await prefs.setString("photo", userData['avatar_url'] ?? "");
  //
  //                 if (userInfo['type'] == 'owner') {
  //                   Navigator.pushReplacement(context,
  //                       MaterialPageRoute(builder: (_) => Landlord_Homepage()));
  //                 } else {
  //                   Navigator.pushReplacement(
  //                       context, MaterialPageRoute(builder: (_) => HomePage()));
  //                 }
  //               }
  //             }
  //           } else {
  //             print("فشل إنشاء الحساب: ${registerResponse.body}");
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               SnackBar(content: Text("فشل إنشاء الحساب بواسطة GitHub")),
  //             );
  //           }
  //         }
  //       } else {
  //         throw Exception('Failed to fetch user data from GitHub');
  //       }
  //     } else {
  //       throw Exception('Failed to exchange code for access token');
  //     }
  //   } catch (e) {
  //     print('GitHub Sign-In Error: $e');
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text("حدث خطأ أثناء تسجيل الدخول بـ GitHub")),
  //     );
  //   }
  // }
  // Future<Map<String, String>?> showGitHubLoginDialog(
  //     BuildContext context) async {
  //   final emailController = TextEditingController();
  //   final passwordController = TextEditingController();
  //   final nameController = TextEditingController();
  //
  //   return showDialog<Map<String, String>>(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (BuildContext context) {
  //       return AlertDialog(
  //         title: Text("تسجيل الدخول باستخدام GitHub"),
  //         content: SingleChildScrollView(
  //           child: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             children: [
  //               TextField(
  //                 controller: emailController,
  //                 decoration: InputDecoration(
  //                   labelText: "بريد GitHub الإلكتروني",
  //                 ),
  //                 keyboardType: TextInputType.emailAddress,
  //               ),
  //               SizedBox(height: 10),
  //               TextField(
  //                 controller: passwordController,
  //                 decoration: InputDecoration(
  //                   labelText: "كلمة مرور GitHub",
  //                 ),
  //                 obscureText: true,
  //               ),
  //               SizedBox(height: 10),
  //               TextField(
  //                 controller: nameController,
  //                 decoration: InputDecoration(
  //                   labelText: "الاسم (اختياري)",
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //         actions: <Widget>[
  //           TextButton(
  //             onPressed: () => Navigator.of(context).pop(),
  //             child: Text("إلغاء"),
  //           ),
  //           TextButton(
  //             onPressed: () {
  //               if (emailController.text.isNotEmpty &&
  //                   passwordController.text.isNotEmpty) {
  //                 Navigator.of(context).pop({
  //                   'email': emailController.text,
  //                   'password': passwordController.text,
  //                   'name': nameController.text.isNotEmpty
  //                       ? nameController.text
  //                       : 'GitHub User',
  //                 });
  //               }
  //             },
  //             child: Text("تسجيل الدخول"),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  Future<String?> showAccountTypeDialog(BuildContext context) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("choose the type of account".tr),
          content: Text("Do you to login as a renter or owner ?".tr),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop("owner"),
              child: Text("owner".tr),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop("renter"),
              child: Text("renter".tr),
            ),
          ],
        );
      },
    );
  }

  Future<Map<String, dynamic>?> getUserInfo(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${Token.baseUrl1}/api/me'),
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
}

class Login1 extends State<Login> {
  GlobalKey<FormState> formState = GlobalKey();
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  bool isRememberme = false;
  bool _obscureText = true;
  bool _isLoading = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Post_Login_Data() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(
            '${Token.baseUrl1}/api/login?email=${email.text}&password=${password.text}'),
        headers: {'Accept': 'application/json'},
      );

      final jsonResponse = json.decode(response.body);

      if (response.statusCode != 200 || jsonResponse['token'] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Your password or email is incorrect",
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final token = jsonResponse['token'];
      await Token.storeToken(token);

      final storage = FlutterSecureStorage();

      await storage.write(key: 'user_password_hash', value: password.text);

      final userInfo = await AuthService().getUserInfo(token);
      if (userInfo != null) {
        if (isRememberme) {
          await _saveUserEmailPassword();
        } else {
          await _clearSavedCredentials();
        }

        if (userInfo['type'] == 'owner') {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => Landlord_Homepage()));
        } else {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => HomePage()));
        }
      }
    } catch (e) {
      print('Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleRememberMe(bool? value) {
    if (value == null) return;

    setState(() {
      isRememberme = value;
    });

    if (isRememberme) {
      if (email.text.isNotEmpty && password.text.isNotEmpty) {
        _saveUserEmailPassword();
      }
    } else {
      _clearSavedCredentials();
    }
  }

  Future<void> _clearSavedCredentials() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('email');
    await prefs.remove('password');
    await prefs.setBool('isRememberMe', false);
  }

  Future<void> _saveUserEmailPassword() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('email', email.text);
    await prefs.setString('password', password.text);
    await prefs.setBool('isRememberMe', isRememberme);
    print(
        'Credentials saved: email=${email.text}, password=${password.text}, rememberme=$isRememberme');
  }

  Future<void> _loadSavedCredentials() async {
    print("////////////////////////////////////////");
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      isRememberme = prefs.getBool('isRememberMe') ?? false;
      if (isRememberme) {
        email.text = prefs.getString('email') ?? '';
        password.text = prefs.getString('password') ?? '';
        print(
            'Credentials loaded: email=${email.text}, password=${password.text}, rememberme=$isRememberme');
      } else {
        print('Remember me is false, no credentials loaded.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Image(
              image: AssetImage("assets/images/loginBackground.jpg"),
              fit: BoxFit.fill,
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height),
          Container(
            color: Colors.black45,
            height: MediaQuery.of(context).size.height,
            width: MediaQuery.of(context).size.width / 1.2,
            child: Padding(
              padding: const EdgeInsets.only(top: 200, left: 10, right: 5),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(
                      "Login".tr,
                      style: GoogleFonts.adamina(
                        // أو roboto أو أي خط تريده
                        textStyle: TextStyle(fontSize: 50, color: Colors.white),
                      ),
                    ),
                    buildSigninSection(),
                    SizedBox(
                      height: 40,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: Divider(
                              color: Colors.grey,
                              thickness: 1,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            "LoginWith".tr,
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            // padding: const EdgeInsets.all(0.0),

                            padding: const EdgeInsets.only(right: 10),
                            child: Divider(
                              color: Colors.grey,
                              thickness: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.only(left: 122, top: 20, right: 80),
                      child: Row(
                        children: [
                          SizedBox(height: 20),

                          ElevatedButton(
                            onPressed: () async {
                              GoogleSignInAccount? account =
                              await AuthService().signInWithGoogle(context);
                              if (account != null) {
                                SharedPreferences prefs =
                                await SharedPreferences.getInstance();
                                await prefs.setString("email", account.email);
                                await prefs.setString(
                                    "name", account.displayName ?? "");
                                await prefs.setString(
                                    "photo", account.photoUrl ?? "");

                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (_) => HomePage()),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(

                              backgroundColor: Colors.black45,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30)),
                            ),
                            child: FaIcon(
                              FontAwesomeIcons.google,
                              color: Colors.white,

                            ),
                          ),

                          SizedBox(width: 10),

                          // ElevatedButton(
                          //   onPressed: () async {
                          //     UserCredential? userCredential =
                          //     await AuthService().signInWithGitHub(context);
                          //     if (userCredential != null) {
                          //       print(
                          //           'تم تسجيل الدخول! ${userCredential.user?.displayName}');
                          //     }
                          //   },
                          //   style: ElevatedButton.styleFrom(
                          //     backgroundColor: Colors.black45,
                          //     padding: EdgeInsets.symmetric(
                          //         horizontal: 12, vertical: 12),
                          //     shape: RoundedRectangleBorder(
                          //         borderRadius: BorderRadius.circular(30)),
                          //   ),
                          //   child: FaIcon(FontAwesomeIcons.github,
                          //       color: Colors.white),
                          // ),
                        ],
                      ),
                    ),
                    SizedBox(height: 50),
                    ElevatedButton(
                      style: ButtonStyle(
                        textStyle: MaterialStateProperty.all(
                          TextStyle(color: Colors.black54),
                        ),
                        backgroundColor:
                        MaterialStateProperty.all(Colors.white),
                        padding: MaterialStateProperty.all(
                          EdgeInsets.symmetric(horizontal: 60, vertical: 15),
                        ),
                        shape: MaterialStateProperty.all(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                      onPressed: () {
                        if (formState.currentState!.validate()) {
                          Post_Login_Data();
                        }
                      },
                      child: Container(
                        width: 88,
                        // height: 50,
                        child: Center(
                          child: _isLoading
                              ? CircularProgressIndicator(
                            color: Colors.black,
                          )
                              : Text(
                            'Login'.tr,
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Container buildSigninSection() {
    return Container(
      margin: EdgeInsets.only(top: 20),
      child: Form(
        key: formState,
        child: Column(
          children: [
            TextFormField(
                keyboardType: TextInputType.emailAddress,
                controller: email,
                style: TextStyle(color: Colors.white),
                onChanged: (value) {
                  setState(() {
                    email.text = value;
                  });
                },
                validator: (val) {
                  if (val!.isEmpty) {
                    return "The Field is empty".tr;
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                      .hasMatch(val)) {
                    return "Must be a valid email address".tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.email,
                    color: Colors.white70,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.all(Radius.circular(35.0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.all(Radius.circular(35.0)),
                  ),
                  contentPadding: EdgeInsets.all(10),
                  hintText: "email".tr,
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                )),
            SizedBox(height: 15),
            TextFormField(
                keyboardType: TextInputType.text,
                obscureText: _obscureText,
                style: TextStyle(color: Colors.white),
                controller: password,
                onChanged: (value) {
                  setState(() {
                    password.text = value;
                  });
                },
                validator: (val) {
                  if (val!.isEmpty) {
                    return "The Field is empty".tr;
                  }
                  if (val.length < 5) {
                    return "must be at least 5 elements".tr;
                  }
                },
                decoration: InputDecoration(
                  suffixIconColor: Colors.white70,
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                    icon: _obscureText
                        ? Icon(Icons.visibility)
                        : Icon(Icons.visibility_off),
                  ),
                  prefixIcon: Icon(
                    Icons.lock,
                    color: Colors.white70,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.all(Radius.circular(35.0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.all(Radius.circular(35.0)),
                  ),
                  contentPadding: EdgeInsets.all(10),
                  hintText: "******",
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                )
              // style: TextStyle(
              //     color: Theme.of(context).textTheme.bodyLarge!.color),
            ),
            SizedBox(
              height: 10,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: isRememberme,
                      activeColor: Colors.white70,
                      onChanged: (value) => _handleRememberMe(value!),
                    ),
                    Text("Remember me".tr,
                        style: TextStyle(fontSize: 12, color: Colors.white70))
                  ],
                ),
                InkWell(
                  child: Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 20),
                    alignment: Alignment.topRight,
                    child: Text(
                      "Forgot password ?".tr,
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
