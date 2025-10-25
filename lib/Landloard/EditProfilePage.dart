import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../Token.dart';

class EditProfilePage extends StatefulWidget {
  final String name;
  final String phone;

  EditProfilePage({required this.name, required this.phone});

  @override
  _EditProfilePageState createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _storage = FlutterSecureStorage();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  bool isLoading = false;
  bool isPasswordVisible = false;
  bool _isPasswordVerified = false;
  String? _savedPasswordHash;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _phoneController = TextEditingController(text: widget.phone);
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();

    _loadSavedPassword();
  }

  Future<void> _loadSavedPassword() async {
    _savedPasswordHash = await _storage.read(key: 'user_password_hash');
  }

  void _verifyCurrentPassword() {
    if (_currentPasswordController.text.isEmpty) {
      Get.snackbar("Error", "Please enter your current password");
      return;
    }

    if (_currentPasswordController.text == _savedPasswordHash) {
      setState(() => _isPasswordVerified = true);
      Get.snackbar("Success", "Password verified");
    } else {
      Get.snackbar("Error", "Incorrect current password");
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_newPasswordController.text.isNotEmpty &&
        _newPasswordController.text != _confirmPasswordController.text) {
      Get.snackbar("Error", "Passwords don't match");
      return;
    }

    final token = await Token.getToken();
    setState(() => isLoading = true);

    try {
      var headers = {
        'Accept': 'application/json',
        'Authorization': 'bearer $token',
        'Content-Type': 'application/json'
      };

      var request = http.Request(
          'POST',
          Uri.parse('${Token.baseUrl1}/api/profile/edit')
      );

      request.body = json.encode({
        "name": _nameController.text,
        "phone": _phoneController.text,
        "password": _newPasswordController.text.isNotEmpty
            ? _newPasswordController.text
            : null,
      });

      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        if (_newPasswordController.text.isNotEmpty) {
          await _storage.write(
            key: 'user_password_hash',
            value: _newPasswordController.text,
          );
        }

        Get.back(result: true);
        Get.snackbar("Success", "Profile updated successfully");
      } else {
        Get.snackbar("Error", "Failed to update profile");
      }
    } catch (e) {
      Get.snackbar("Error", e.toString());
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.grey.shade300.withOpacity(0.28),
              Colors.grey.shade300.withOpacity(0.28),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.all(24),
              margin: EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.grey.shade300.withOpacity(0.25),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    spreadRadius: 5,
                    offset: Offset(0, 10),
                  ),
                ],
                backgroundBlendMode: BlendMode.overlay,
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Edit Profile".tr,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              blurRadius: 10,
                              color: Colors.black.withOpacity(0.5),
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 24),
                      _buildGlassInputField(
                        controller: _nameController,
                        label: "Name".tr,
                        icon: Icons.person,
                        readOnly: true,
                      ),
                      SizedBox(height: 16),
                      _buildGlassInputField(
                        controller: _phoneController,
                        label: "Phone".tr,
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                      ),

                      if (!_isPasswordVerified) ...[
                        SizedBox(height: 16),
                        _buildGlassPasswordField(
                          controller: _currentPasswordController,
                          label: "Current Password",
                          isCurrent: true,
                        ),
                        SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _verifyCurrentPassword,
                          child: Text("Verify Password".tr,style: TextStyle(color: Colors.deepOrangeAccent),),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.3),
                            padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                          ),
                        ),
                      ] else ...[
                        SizedBox(height: 16),
                        _buildGlassPasswordField(
                          controller: _newPasswordController,
                          label: "New Password".tr,
                        ),
                        SizedBox(height: 16),
                        _buildGlassPasswordField(
                          controller: _confirmPasswordController,
                          label: "Confirm Password".tr,
                        ),
                        SizedBox(height: 28),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.3),
                            padding: EdgeInsets.symmetric(horizontal: 50, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.5),
                                width: 1.5,
                              ),
                            ),
                            elevation: 8,
                            shadowColor: Colors.black.withOpacity(0.4),
                          ),
                          onPressed: isLoading ? null : _updateProfile,
                          child: isLoading
                              ? CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          )
                              : Text(
                            "Save Changes".tr,
                            style: TextStyle(
                              color:Colors.deepOrangeAccent,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  blurRadius: 5,
                                  color: Colors.black.withOpacity(0.3),
                                  offset: Offset(1, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: Colors.white),
      readOnly: readOnly,
      enableInteractiveSelection: !readOnly,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.7),
            width: 2,
          ),
        ),
      ),
      validator: (value) => value!.isEmpty ? "Please enter $label" : null,
    );
  }

  Widget _buildGlassPasswordField({
    required TextEditingController controller,
    required String label,
    bool isCurrent = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !isPasswordVisible && !isCurrent,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
        prefixIcon: Icon(Icons.lock, color: Colors.white.withOpacity(0.7)),
        suffixIcon: !isCurrent ? IconButton(
          icon: Icon(
            isPasswordVisible ? Icons.visibility : Icons.visibility_off,
            color: Colors.white.withOpacity(0.7),
          ),
          onPressed: () => setState(() => isPasswordVisible = !isPasswordVisible),
        ) : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.7),
            width: 2,
          ),
        ),
      ),
      validator: (value) {
        if (controller == _newPasswordController && value!.isNotEmpty && value.length < 6) {
          return "Password must be at least 6 characters";
        }
        return null;
      },
    );
  }
}