import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class AuthSession {
  final String username;
  final String role;
  final String token;
  final String deviceId;
  final String deviceName;

  const AuthSession({
    required this.username,
    required this.role,
    required this.token,
    required this.deviceId,
    required this.deviceName,
  });

  bool get isAdmin => role == 'admin';
}

/// Menyimpan sesi login di perangkat ini. Satu akun bisa dipakai di 3 perangkat.
class AuthService {
  static const _tokenKey = 'cala_session_token';
  static const _usernameKey = 'cala_session_username';
  static const _roleKey = 'cala_session_role';
  static const _deviceIdKey = 'cala_device_id';
  static const _deviceNameKey = 'cala_device_name';

  static AuthSession? _session;

  /// Dipantau oleh root app supaya layar login/admin otomatis berubah.
  static final ValueNotifier<AuthSession?> sessionChanges =
      ValueNotifier<AuthSession?>(null);

  static AuthSession? get session => _session;
  static bool get isLoggedIn => _session != null;

  static String defaultDeviceName() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iPhone';
      case TargetPlatform.macOS:
        return 'Mac';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.linux:
        return 'Linux';
      default:
        return 'Perangkat';
    }
  }

  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final username = prefs.getString(_usernameKey);
    if (token == null || username == null) return;

    ApiService.token = token;
    try {
      final res = await ApiService.me();
      final user = Map<String, dynamic>.from(res['user'] as Map);
      await _persist(
        token: token,
        username: username,
        role: user['role'] as String? ?? 'user',
        deviceId: prefs.getString(_deviceIdKey) ?? await _deviceId(),
        deviceName: prefs.getString(_deviceNameKey) ?? defaultDeviceName(),
      );
    } catch (_) {
      ApiService.token = null;
      await prefs.remove(_tokenKey);
      await prefs.remove(_usernameKey);
      await prefs.remove(_roleKey);
    }
  }

  static Future<AuthSession> login(
    String username,
    String password,
    String deviceName,
  ) async {
    final deviceId = await _deviceId();
    final res = await ApiService.login(username.trim(), password, deviceId, deviceName);
    final token = res['token'] as String;
    final user = Map<String, dynamic>.from(res['user'] as Map);

    await _persist(
      token: token,
      username: user['username'] as String,
      role: user['role'] as String? ?? 'user',
      deviceId: deviceId,
      deviceName: deviceName,
    );
    return _session!;
  }

  static Future<void> logout() async {
    try {
      await ApiService.logout();
    } catch (_) {
      // Token sudah tidak valid — tetap keluar dari perangkat ini.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_roleKey);
    ApiService.token = null;
    _session = null;
    sessionChanges.value = null;
  }

  static Future<void> _persist({
    required String token,
    required String username,
    required String role,
    required String deviceId,
    required String deviceName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_usernameKey, username);
    await prefs.setString(_roleKey, role);
    await prefs.setString(_deviceIdKey, deviceId);
    await prefs.setString(_deviceNameKey, deviceName);
    ApiService.token = token;
    _session = AuthSession(
      username: username,
      role: role,
      token: token,
      deviceId: deviceId,
      deviceName: deviceName,
    );
    sessionChanges.value = _session;
  }

  static Future<String> _deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null) return existing;
    final random = Random.secure().nextInt(1 << 32).toRadixString(16);
    final id = 'dev-${DateTime.now().millisecondsSinceEpoch}-$random';
    await prefs.setString(_deviceIdKey, id);
    return id;
  }
}
