import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:attendance_app/services/auth_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  // Server uchun base URL. O'zingizning serveringizga sozlang.
  static const String baseUrl = 'https://legged-banker-showplace.ngrok-free.dev';
  static const String apiPrefix = '/api';

  static String get _base => '$baseUrl$apiPrefix';

  static Uri _u(String path) => Uri.parse('$_base$path');

  static Map<String, String> _jsonHeaders([String? token]) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static String _extractError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body['error'] != null) return body['error'].toString();
      if (body is Map && body['message'] != null) return body['message'].toString();
    } catch (_) {}
    return 'HTTP ${res.statusCode}';
  }

  // ============ AUTH ============

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final res = await http.post(
      _u('/auth/login'),
      headers: _jsonHeaders(),
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      log('Login successful, tokens: ${data['access_token']}, ${data['refresh_token']}');
      await AuthStorage.saveTokens(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      return data;
    }
    throw ApiException(res.statusCode, _extractError(res));
  }

  static Future<void> register({
    required String username,
    required String password,
    required String phone,
    required String email,
    required File photo,
  }) async {
    final req = http.MultipartRequest('POST', _u('/auth/register'));
    req.fields['username'] = username;
    req.fields['password'] = password;
    req.fields['phone'] = phone;
    req.fields['email'] = email;
    req.files.add(await http.MultipartFile.fromPath('photo', photo.path));

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 201 || res.statusCode == 200) return;
    throw ApiException(res.statusCode, _extractError(res));
  }

  static Future<bool> _refresh() async {
    final refresh = await AuthStorage.getRefreshToken();
    if (refresh == null) return false;
    final res = await http.post(
      _u('/auth/refresh'),
      headers: _jsonHeaders(),
      body: jsonEncode({'refresh_token': refresh}),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      await AuthStorage.saveAccessToken(data['access_token'] as String);
      return true;
    }
    return false;
  }

  // Avtorizatsiyali so'rov yuborish. 401 holatida bir marta refresh qiladi.
  static Future<http.Response> _authed(
      Future<http.Response> Function(String token) call) async {
    var token = await AuthStorage.getAccessToken();
    if (token == null) throw ApiException(401, 'no token');
    var res = await call(token);
    if (res.statusCode == 401) {
      final ok = await _refresh();
      if (!ok) throw ApiException(401, 'refresh failed');
      token = await AuthStorage.getAccessToken();
      res = await call(token!);
    }
    return res;
  }

  // ============ LOCATION ============

  static Future<Map<String, dynamic>> getLocation() async {
    final res = await _authed((t) => http.get(
          _u('/location'),
          headers: _jsonHeaders(t),
        ));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(res.statusCode, _extractError(res));
  }

  // ============ ATTENDANCE ============

  static Future<Map<String, dynamic>> checkIn() async {
    final res = await _authed((t) => http.post(
          _u('/attendance/checkin'),
          headers: _jsonHeaders(t),
        ));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(res.statusCode, _extractError(res));
  }

  static Future<Map<String, dynamic>> checkOut() async {
    final res = await _authed((t) => http.post(
          _u('/attendance/checkout'),
          headers: _jsonHeaders(t),
        ));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(res.statusCode, _extractError(res));
  }

  // ============ FAYL ============

  // Server uploaddagi fayl URL'ini to'liq qiladi: "/uploads/..." -> "http://.../uploads/..."
  static String resolvePhotoUrl(String photoUrl) {
    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return photoUrl;
    }
    return '$baseUrl$photoUrl';
  }

  // URL'dan rasm yuklab olish.
  static Future<List<int>> downloadBytes(String url) async {
    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) return res.bodyBytes;
    throw ApiException(res.statusCode, 'download failed');
  }
}
