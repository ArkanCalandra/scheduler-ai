import 'package:flutter/foundation.dart';

/// Stub untuk web: tidak ada notifikasi lokal, pengingat ditangani browser.
class NotificationService {
  static Future<void> init() async {
    debugPrint('[web] Notifikasi lokal tidak tersedia, pakai pengingat browser.');
  }

  static Future<void> scheduleNotification({
    required int id,
    int? preId,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required int preAlarmMinutes,
  }) async {}

  static Future<void> cancel(int id) async {}

  static Future<void> cancelAll() async {}
}
