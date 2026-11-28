import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/schedule_model.dart';
import 'auth_service.dart';

/// Penyimpanan jadwal lokal. Kunci per pengguna supaya data user lain
/// di perangkat yang sama tidak pernah ikut terbaca.
class DatabaseService {
  static const _baseKey = 'schedules_v2';

  /// Dipanggil service sinkronisasi setiap data berubah.
  static void Function()? onChanged;

  static String get _key {
    final username = AuthService.session?.username;
    return username == null ? '${_baseKey}_anonymous' : '${_baseKey}_$username';
  }

  static Future<void> init() async {
    try {
      await _cleanOldSchedules();
    } catch (_) {}
  }

  // Auto-delete jadwal yang udah lewat lebih dari 30 hari
  static Future<void> _cleanOldSchedules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final all = await getAll();
      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      final filtered = all.where((s) => s.scheduledTime.isAfter(cutoff)).toList();
      await prefs.setString(_key, jsonEncode(filtered.map((e) => e.toMap()).toList()));
    } catch (_) {}
  }

  static Future<int> insert(ScheduleModel s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getAll();
      list.add(s);
      await prefs.setString(_key, jsonEncode(list.map((e) => e.toMap()).toList()));
    } catch (_) {}
    onChanged?.call();
    return s.id;
  }

  /// Ganti seluruh daftar tanpa memicu sinkronisasi (dipakai saat pull).
  static Future<void> replaceAll(List<ScheduleModel> schedules) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(schedules.map((e) => e.toMap()).toList()));
    } catch (_) {}
  }

  static Future<List<ScheduleModel>> getAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final now = DateTime.now();
      return decoded
          .map((e) {
            try {
              return ScheduleModel.fromMap(Map<String, dynamic>.from(e));
            } catch (_) {
              return null;
            }
          })
          .whereType<ScheduleModel>()
          .toList()
        ..sort((a, b) {
          final aPast = a.scheduledTime.isBefore(now);
          final bPast = b.scheduledTime.isBefore(now);
          if (aPast && !bPast) return 1;  // a is past, b is future -> a comes after b
          if (!aPast && bPast) return -1; // a is future, b is past -> a comes before b
          if (!aPast && !bPast) {
            // both are future -> sort ascending (closest to now first)
            return a.scheduledTime.compareTo(b.scheduledTime);
          } else {
            // both are past -> sort descending (newest past first)
            return b.scheduledTime.compareTo(a.scheduledTime);
          }
        });
    } catch (_) {
      return [];
    }
  }

  static Future<List<ScheduleModel>> getUpcoming() async {
    try {
      final all = await getAll();
      final now = DateTime.now();
      return all.where((s) => s.scheduledTime.isAfter(now)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> delete(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getAll();
      list.removeWhere((e) => e.id == id);
      await prefs.setString(_key, jsonEncode(list.map((e) => e.toMap()).toList()));
    } catch (_) {}
    onChanged?.call();
  }

  static Future<void> deleteAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
    onChanged?.call();
  }
}
