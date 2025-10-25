import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
class Token {
  static const String _tokenKey = 'user_token';
  // 192.168.1.104   192.168.1.104
  static const String baseUrl1 = 'http://10.0.2.2:8000';
  static const String baseUrl2 = 'http://10.0.2.2:8000';


  static Future<void> storeToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    print('Token saved: $token');
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    print('Retrieved token: $token');
    return token;
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Future<void> storeUserData(String token, Map<String, dynamic> userInfo) async {
    final storage = FlutterSecureStorage();
    final prefs = await SharedPreferences.getInstance();

    final userId = userInfo['id'] ?? 'unknown';
    final userType = userInfo['type'] ?? 'renter';

    await storage.write(key: 'user_token_$userId', value: token);
    await prefs.setString('current_user_id', userId);
    await prefs.setString('current_user_type', userType);
  }

  static Future<String?> getCurrentToken() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('current_user_id');

    if (userId != null) {
      final storage = FlutterSecureStorage();
      return await storage.read(key: 'user_token_$userId');
    }
    return null;
  }


// Token.dart
  static String getUserIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        throw Exception('Invalid token');
      }

      final payload = _decodeBase64(parts[1]);
      final payloadMap = json.decode(payload);

      // جرب الحقول المختلفة التي قد تحتوي على user id
      final userId = payloadMap['sub'] ??
          payloadMap['user_id'] ??
          payloadMap['id'] ??
          payloadMap['userId'] ??
          '';

      if (userId.isEmpty) {
        throw Exception('User ID not found in token');
      }

      return userId.toString();
    } catch (e) {
      print('Error parsing token: $e');
      throw Exception('Failed to parse token: $e');
    }
  }
  static String _decodeBase64(String str) {
    String output = str.replaceAll('-', '+').replaceAll('_', '/');

    switch (output.length % 4) {
      case 0:
        break;
      case 2:
        output += '==';
        break;
      case 3:
        output += '=';
        break;
      default:
        throw Exception('Illegal base64url string!"');
    }

    return utf8.decode(base64Url.decode(output));
  }

}