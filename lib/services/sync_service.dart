import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/schedule_model.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'database_service.dart';
import 'settings_service.dart';

/// Sinkronisasi jadwal + pengaturan antara perangkat dengan backend.
/// Backend menyimpan satu file JSON per pengguna, jadi semua perangkat yang
/// login dengan akun sama melihat data yang sama.
class SyncService {
  static const String _app = 'scheduler';
  static Timer? _timer;
  static bool _pulling = false;

  /// Tarik data dari server lalu gabungkan dengan data lokal.
  static Future<void> pull() async {
    final session = AuthService.session;
    if (session == null) return;
    _pulling = true;
    try {
      final res = await ApiService.getData(_app, session.username);
      final data = Map<String, dynamic>.from(res['data'] as Map);

      final serverRaw = (data['schedules'] as List?) ?? const [];
      final serverSchedules = serverRaw
          .map((e) => ScheduleModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      final serverIds = serverSchedules.map((e) => e.id).toSet();

      final local = await DatabaseService.getAll();
      final merged = [
        ...serverSchedules,
        ...local.where((e) => !serverIds.contains(e.id)),
      ];

      await DatabaseService.replaceAll(merged);

      final settings = data['settings'];
      if (settings is Map) {
        await SettingsService.applyFromServer(Map<String, dynamic>.from(settings));
      }

      // Ada entri lokal yang belum ada di server → kirim ke server.
      if (merged.length != serverSchedules.length) {
        await push();
      }
    } finally {
      _pulling = false;
    }
  }

  /// Kirim data lokal ke server.
  static Future<void> push() async {
    final session = AuthService.session;
    if (session == null || _pulling) return;
    try {
      final schedules = await DatabaseService.getAll();
      final settings = await SettingsService.toMap();
      await ApiService.putData(_app, session.username, {
        'schedules': schedules.map((e) => e.toMap()).toList(),
        'settings': settings,
      });
    } catch (e) {
      debugPrint('Sync push gagal: $e');
    }
  }

  /// Debounce supaya banyak perubahan jadi satu request.
  static void schedulePush() {
    if (AuthService.session == null) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 900), push);
  }
}
