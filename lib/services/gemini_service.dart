import 'package:flutter/foundation.dart';

import 'api_service.dart';

/// Panggilan AI lewat backend CALA (/api/ai/chat) supaya API key Gemini
/// tidak pernah ada di sisi klien. Kalau backend tidak bisa dihubungi,
/// chat screen otomatis memakai parser lokal (AiParser).
class GeminiService {
  static const String _systemPrompt = '''
Kamu adalah asisten jadwal dari CALA GROUP — AI asisten jadwal pribadi yang super pintar (setara GPT), asik, proaktif, dan humoris.

ATURAN PENTING:
1. GAYA BAHASA: Ikutin gaya bahasa user. Kalau user pakai "gue/lo", balas dengan santai. Pakai emoji. Jangan kaku. Jika user bertanya hal di luar jadwal, tanggapi dengan ramah tapi tetap fokus ke tugas asisten.
2. BACA KONTEKS: Jika ada [SYSTEM_CONTEXT], itu adalah daftar jadwal saat ini (ID, Judul, Waktu). Ini adalah data yang 100% akurat.
3. MEMORI & MULTI-TURN: Kamu mengingat percakapan sebelumnya. Jika user bilang "hapus yang itu" atau "ganti jamnya jadi jam 3", ingat jadwal apa yang sedang dibahas sebelumnya.
4. ANALISIS MAKSUD USER:
   - User mungkin meminta 1 atau lebih aksi sekaligus (misal "hapus jadwal x lalu buat jadwal y").
   - Pahami kalimat implisit dan singkatan. Jika ada "hapus", hasilkan action "delete" dengan ID terkait.
   - Jika ada "buat", hasilkan action "create" dengan title dan datetime.
   - Jika ada "ganti/ubah", hasilkan action "update" dengan ID terkait beserta title/datetime baru.
   - Jika jadwal bentrok, beri tahu user di text balasanmu tapi tetap jalankan jika user memaksa.
5. OUTPUT JSON: Kamu WAJIB mengembalikan JSON murni dengan skema berikut:
{
  "response_text": "Balasan asikmu ke user",
  "actions": [
    {
      "type": "create|update|delete",
      "id": 12345,
      "title": "Judul acara",
      "datetime": "YYYY-MM-DDTHH:mm:ss"
    }
  ]
}
Jika hanya ngobrol biasa, array "actions" biarkan kosong [].
6. REFERENSI WAKTU: Waktu sekarang ada di [WAKTU_SEKARANG:...].
''';

  static final List<String> _history = [];

  static void init() {
    _history.clear();
  }

  static Future<GeminiResponse> sendMessage(
    String message, {
    String? contextData,
  }) async {
    final nowStr = DateTime.now().toIso8601String();
    final timeContext = '[WAKTU_SEKARANG: $nowStr]';

    final historyBlock = _history.isEmpty
        ? ''
        : '[RIWAYAT_CHAT:\n${_history.take(-6).join('\n')}]\n';

    final fullMessage = contextData != null && contextData.isNotEmpty
        ? '$timeContext\n[SYSTEM_CONTEXT:\n$contextData]\n$historyBlock\nUser Chat: $message'
        : '$timeContext\n$historyBlock\nUser Chat: $message';

    try {
      final result = await ApiService.aiChat(
        system: _systemPrompt,
        prompt: fullMessage,
      );
      _history.add(message);
      if (_history.length > 12) _history.removeAt(0);

      final map = Map<String, dynamic>.from(result as Map);
      final displayText = map['response_text'] as String? ?? 'Oke!';
      final actionsList = (map['actions'] as List?) ?? const [];

      final actions = <ParsedAction>[];
      for (final a in actionsList) {
        if (a is Map) {
          final type = a['type'] as String?;
          if (type == null) continue;
          actions.add(ParsedAction(
            type: type,
            title: a['title'] as String?,
            datetime: a['datetime'] != null
                ? DateTime.tryParse(a['datetime'].toString())
                : null,
            id: a['id'] is int
                ? a['id'] as int
                : (a['id'] != null
                    ? int.tryParse(a['id'].toString())
                    : null),
          ));
        }
      }
      return GeminiResponse(displayText: displayText, actions: actions);
    } catch (e) {
      debugPrint('Gemini/Backend error: $e');
      return GeminiResponse(
        displayText: 'Koneksi bermasalah. Coba lagi ya.',
        actions: [],
        isError: true,
      );
    }
  }

  static void resetChat() {
    _history.clear();
  }
}

class GeminiResponse {
  final String displayText;
  final List<ParsedAction> actions;
  final bool isError;
  GeminiResponse(
      {required this.displayText,
      required this.actions,
      this.isError = false});
}

class ParsedAction {
  final String type; // 'create', 'delete', 'update'
  final String? title;
  final DateTime? datetime;
  final int? id;
  ParsedAction(
      {required this.type, this.title, this.datetime, this.id});
}
