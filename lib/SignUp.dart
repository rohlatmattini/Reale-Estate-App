import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_estate/HomePage.dart';
import 'Landloard/LandLord_HomePage.dart';
import 'Term&Condition.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'Token.dart';

class Signup extends StatefulWidget {
  @override
  State<Signup> createState() => Signup1();
}

class Signup1 extends State<Signup> {

  bool _isLoading = false;
  Timer? _timer;


  // var request = http.MultipartRequest('POST', Uri.parse('http://10.0.2.2:8000/api/register'));
    // request.fields.addAll({
  Future<void> Post_SignUp_Data() async {

    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });


    try {


      final accountType = isOwner == true ? "owner" : "renter";
      print("Sending data: type=$accountType");

      var response = await http.post(
        Uri.parse('${Token.baseUrl1}/api/register'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'name': User_Name.text,
          'phone': phone.text,
          'email': email.text,
          'password': password.text,
          'type': accountType,
        }),
      );


      try{

        _timer = Timer(Duration(seconds: 20), () {
          if (_isLoading) {
            print('Request timed out, resending...');
            Post_SignUp_Data();
          }
        });
        _timer?.cancel();

        if (response.statusCode == 200) {
        final token = json.decode(response.body)['token'];
        print("Success! Token: $token");
        Token.storeToken(token);
        final storage = FlutterSecureStorage();
        await storage.write(key: 'user_password_hash', value: password.text);
        if (isOwner == true) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => Landlord_Homepage()),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => HomePage()),
          );
        }
      } else {
        _handleErrorResponse(response.statusCode);
      }}
      catch (e) {
        print('Error: $e');
        _showSnackBar("An error occurred: $e");}
    } catch (e) {
      print('Error: $e');
      _showSnackBar("An error occurred: $e");

    }
    finally {
      setState(() {
        _isLoading = false;
      });
    }
  }



  void _handleErrorResponse(int statusCode) {
    print('Login failed with status code: $statusCode');
    if (statusCode == 503) {
      _showSnackBar("Check your internet connection".tr);
    } else if (statusCode == 408) {
      _showSnackBar("Request Timeout. Please try again.".tr);
    } else {
      _showSnackBar("Your Password or Email is incorrect".tr);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: Colors.black45,
      content: Text(message),
      duration: Duration(seconds: 2),
    ));
  }

  GlobalKey<FormState> formState = GlobalKey();
  TextEditingController User_Name = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController phone = TextEditingController();
  TextEditingController email = TextEditingController();
  // String? userRole;
  bool? isOwner;

  bool isRememberMe = false;
  bool _obscureText = true;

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
              padding: const EdgeInsets.only(top: 160, left: 10, right: 5),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(
                      "SignUp".tr,
                      style: GoogleFonts.adamina(
                        // أو roboto أو أي خط تريده
                        textStyle: TextStyle(fontSize: 40, color: Colors.white),
                      ),
                    ),
                    SizedBox(height: 20),
                    buildSignupSection(),
                    SizedBox(height: 70),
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
                          Post_SignUp_Data();
                        }
                      },
                      child:Container(
                        width: 88,
                        // height: 50,
                        child: Center(
                          child: _isLoading
                              ? CircularProgressIndicator(
                            color: Colors.black,
                          )
                              : Text(
                            'SignUp'.tr,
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

  Container buildSignupSection() {
    return Container(
      margin: EdgeInsets.only(top: 20),
      child: Form(
        key: formState,
        child: Column(
          children: [
            TextFormField(
              keyboardType: TextInputType.text,
              controller: User_Name,
              style: TextStyle(color: Colors.white),
              onChanged: (value) {
                setState(() {
                  User_Name.text = value;
                });
              },
              validator: (val) {
                if (val!.isEmpty) {
                  return "The Field is empty".tr;
                }

              },
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.account_circle,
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
                hintText: "User Name".tr,
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
            ),
            SizedBox(
              height: 10,
            ),
            TextFormField(
                keyboardType: TextInputType.number,
                controller: phone,
                style: TextStyle(color: Colors.white),
                onChanged: (value) {
                  setState(() {
                    phone.text = value;
                  });
                },
                validator: (val) {
                  if (val!.isEmpty) {
                    return "The Field is empty".tr;
                  }
                  if (val.length != 10) {
                    return "must be 10 numbers".tr;
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.phone,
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
                  hintText: "phone".tr,
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                )),
            SizedBox(
              height: 10,
            ),
            TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: Colors.white),
                validator: (val) {
                  if (val!.isEmpty) return "The Field is empty".tr;
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                      .hasMatch(val)) {
                    return "Must be a valid email address".tr;
                  }
                  if (isOwner == null)
                    return "you have to choose the type of account".tr;
                  return null;
                },
                decoration: InputDecoration(
                  hintText: "email".tr,
                  hintStyle: TextStyle(fontSize: 14, color: Colors.white70),
                  prefixIcon: Icon(Icons.email, color: Colors.white70),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.arrow_drop_down, color: Colors.white),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (context) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RadioListTile<bool>(
                              title: Text("owner".tr),
                              value: true,
                              groupValue: isOwner,
                              onChanged: (value) {
                                setState(() {
                                  isOwner = value;
                                });
                                Navigator.pop(context);
                              },
                            ),
                            RadioListTile<bool>(
                              title: Text("renter".tr),
                              value: false,
                              groupValue: isOwner,
                              onChanged: (value) {
                                setState(() {
                                  isOwner = value;
                                });
                                Navigator.pop(context);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.circular(35.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                    borderRadius: BorderRadius.circular(35.0),
                  ),
                  contentPadding: EdgeInsets.all(10),
                ),
              ),

            SizedBox(height: 10),
            if (isOwner != null)
              Text(
                "type of account : ${isOwner! ? "owner" : "renter"}",
                style: TextStyle(color: Colors.white70),
              ),
            SizedBox(height: 10),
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
                  if (val.length < 7) {
                    return "must be at least 6 elements".tr;
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.lock,
                    color: Colors.white70,
                  ),
                  suffixIconColor: Colors.white70,
                  suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                      icon: Icon(_obscureText
                          ? Icons.visibility
                          : Icons.visibility_off)),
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
                )),
            Container(
              width: 200,
              margin: EdgeInsets.only(top: 20),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                    text: "By pressing 'Submit' you agree to our ".tr,
                    style: TextStyle(color: Colors.white70),
                    children: [
                      TextSpan(
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) =>
                                    TermsAndConditionsScreen()));
                          },
                        text: " term & conditions".tr,
                        style: TextStyle(color: Colors.pink),
                      ),
                    ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
