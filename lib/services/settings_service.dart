import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

class SettingsService {
  static const String _preAlarmKey = 'pre_alarm_minutes';
  static const String _userNameKey = 'user_name';
  static const String _aiToneKey = 'ai_tone';

  // Defaults
  static const int defaultPreAlarmMinutes = 5;
  static const String defaultUserName = '';
  static const String defaultAiTone = 'casual';

  /// Dipanggil service sinkronisasi setiap pengaturan berubah.
  static void Function()? onChanged;

  static bool _silent = false;

  /// Kunci per pengguna supaya pengaturan tidak bocor antar akun di satu perangkat.
  static String _key(String base) {
    final username = AuthService.session?.username;
    return username == null ? base : '${base}_$username';
  }

  static Future<int> getPreAlarmMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key(_preAlarmKey)) ?? defaultPreAlarmMinutes;
  }

  static Future<void> setPreAlarmMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(_preAlarmKey), minutes);
    if (!_silent) onChanged?.call();
  }

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(_userNameKey)) ?? defaultUserName;
  }

  static Future<void> setUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(_userNameKey), name);
    if (!_silent) onChanged?.call();
  }

  static Future<String> getAiTone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(_aiToneKey)) ?? defaultAiTone;
  }

  static Future<void> setAiTone(String tone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(_aiToneKey), tone);
    if (!_silent) onChanged?.call();
  }

  /// Terapkan pengaturan dari server tanpa memicu push balik.
  static Future<void> applyFromServer(Map<String, dynamic> settings) async {
    _silent = true;
    try {
      if (settings['preAlarmMinutes'] is int) {
        await setPreAlarmMinutes(settings['preAlarmMinutes'] as int);
      }
      if (settings['userName'] is String) {
        await setUserName(settings['userName'] as String);
      }
      if (settings['aiTone'] is String) {
        await setAiTone(settings['aiTone'] as String);
      }
    } finally {
      _silent = false;
    }
  }

  static Future<Map<String, dynamic>> toMap() async => {
        'preAlarmMinutes': await getPreAlarmMinutes(),
        'userName': await getUserName(),
        'aiTone': await getAiTone(),
      };
}
