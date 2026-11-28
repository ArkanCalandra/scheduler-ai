import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);

  @override
  String toString() => message;
}

/// Klien HTTP ke backend CALA. Base URL lewat --dart-define=API_BASE_URL=...
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000/api',
  );

  static String? token;

  static Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    late http.Response res;
    try {
      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: _headers());
          break;
        case 'POST':
          res = await http.post(uri,
              headers: _headers(), body: body == null ? null : jsonEncode(body));
          break;
        case 'PUT':
          res = await http.put(uri,
              headers: _headers(), body: body == null ? null : jsonEncode(body));
          break;
        case 'PATCH':
          res = await http.patch(uri,
              headers: _headers(), body: body == null ? null : jsonEncode(body));
          break;
        case 'DELETE':
          res = await http.delete(uri,
              headers: _headers(), body: body == null ? null : jsonEncode(body));
          break;
        default:
          throw ApiException(400, 'Metode HTTP tidak didukung: $method');
      }
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(0, 'Tidak bisa menghubungi server. Periksa koneksi internet.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      decoded = null;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    final message = (decoded is Map && decoded['error'] is String)
        ? decoded['error'] as String
        : 'Permintaan gagal (${res.statusCode})';
    throw ApiException(res.statusCode, message);
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
    String deviceId,
    String deviceName,
  ) async {
    final res = await _send('POST', '/auth/login', body: {
      'username': username,
      'password': password,
      'deviceId': deviceId,
      'deviceName': deviceName,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<void> logout() => _send('POST', '/auth/logout', body: {});

  static Future<Map<String, dynamic>> me() async {
    final res = await _send('GET', '/auth/me');
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<Map<String, dynamic>> getData(String app, String username) async {
    final res = await _send('GET', '/data/$app/$username');
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<void> putData(
    String app,
    String username,
    Map<String, dynamic> data,
  ) async {
    await _send('PUT', '/data/$app/$username', body: {'data': data});
  }

  static Future<List<Map<String, dynamic>>> listUsers() async {
    final res = await _send('GET', '/admin/users');
    final users = (res as Map)['users'] as List;
    return users
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> createUser({
    required String username,
    required String password,
    String role = 'user',
    bool seedData = false,
  }) async {
    await _send('POST', '/admin/users', body: {
      'username': username,
      'password': password,
      'role': role,
      'seedData': seedData,
    });
  }

  static Future<void> updateUser(
    String username, {
    String? password,
    String? role,
    bool? active,
    bool? resetDevices,
  }) async {
    await _send('PATCH', '/admin/users/$username', body: {
      if (password != null) 'password': password,
      if (role != null) 'role': role,
      if (active != null) 'active': active,
      if (resetDevices != null) 'resetDevices': resetDevices,
    });
  }

  static Future<void> deleteUser(String username) async {
    await _send('DELETE', '/admin/users/$username');
  }

  static Future<void> resetData(String username, String app) async {
    await _send('POST', '/admin/users/$username/reset/$app', body: {});
  }

  /// Proxy AI: system + prompt dikirim ke backend, backend memanggil Gemini.
  static Future<dynamic> aiChat({
    required String system,
    required String prompt,
    String context = '',
  }) async {
    final res = await _send('POST', '/ai/chat', body: {
      'system': system,
      'prompt': prompt,
      'context': context,
    });
    return (res as Map)['result'];
  }
}
