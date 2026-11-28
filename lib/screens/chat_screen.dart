import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';
import '../models/chat_message.dart';
import '../models/schedule_model.dart';
import '../services/gemini_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/connectivity_service.dart';
import '../services/ai_parser.dart';
import '../services/settings_service.dart';
import '../services/auth_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';
import '../widgets/cala_reveal.dart';
import 'schedule_list_screen.dart';
import 'add_schedule_screen.dart';
import 'settings_screen.dart';
import 'admin_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _addBotMessage('Halo. Gw asisten jadwal dari CALA GROUP.\nKetik jadwal lo dalam bahasa apa aja, gw yang aturin.');
    _handleShortcutAction();
  }

  /// Shortcut PWA (Android long-press / iOS Add to Home Screen) membuka
  /// aplikasi dengan ?action=add atau ?action=list.
  void _handleShortcutAction() {
    if (!kIsWeb) return;
    final action = Uri.base.queryParameters['action'];
    if (action == null || action.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (action == 'add') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddScheduleScreen()),
        );
      } else if (action == 'list') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScheduleListScreen()),
        );
      }
    });
  }

  void _addBotMessage(String text, {MessageType type = MessageType.text}) {
    setState(() {
      _messages.add(ChatMessage(text: text, sender: MessageSender.bot, type: type));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    setState(() {
      _messages.add(ChatMessage(text: text, sender: MessageSender.user));
      _isTyping = true;
    });
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;

    final isOnline = await ConnectivityService.isOnline();
    if (isOnline) {
      final upcomingSchedules = await DatabaseService.getUpcoming();
      String contextStr = upcomingSchedules.isEmpty
          ? 'Kosong'
          : upcomingSchedules.map((s) => 'ID:${s.id} | Judul:${s.title} | Waktu:${s.scheduledTime.toIso8601String()}').join('\n');

      final geminiRes = await GeminiService.sendMessage(text, contextData: contextStr);

      if (!mounted) return;
      setState(() => _isTyping = false);

      if (!geminiRes.isError) {
        if (geminiRes.actions.isNotEmpty) {
          bool hasCreate = false;
          for (final action in geminiRes.actions) {
            if (action.type == 'create' && action.title != null && action.datetime != null) {
              final notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000 + action.title.hashCode;
              final preMins = await SettingsService.getPreAlarmMinutes();
              final preNotifId = preMins > 0 ? notifId + 100000 : null;

              final model = ScheduleModel(
                id: notifId,
                title: action.title!,
                scheduledTime: action.datetime!,
                notificationId: notifId,
                preAlarmMinutes: preMins,
                preNotificationId: preNotifId,
              );
              await DatabaseService.insert(model);
              await NotificationService.scheduleNotification(
                id: notifId,
                preId: preNotifId,
                title: action.title!,
                body: 'Waktunya: ${DateFormat('HH:mm').format(action.datetime!)}',
                scheduledTime: action.datetime!,
                preAlarmMinutes: preMins,
              );
              hasCreate = true;
            } else if (action.type == 'delete' && action.id != null) {
              ScheduleModel? target;
              try { target = upcomingSchedules.firstWhere((s) => s.id == action.id); } catch (_) {}

              if (target != null) {
                await DatabaseService.delete(target.id);
                await NotificationService.cancel(target.notificationId);
              }
            } else if (action.type == 'update' && action.id != null) {
              ScheduleModel? target;
              try { target = upcomingSchedules.firstWhere((s) => s.id == action.id); } catch (_) {}

              if (target != null) {
                final newTitle = action.title ?? target.title;
                final newTime = action.datetime ?? target.scheduledTime;

                await DatabaseService.delete(target.id);
                await NotificationService.cancel(target.notificationId);

                final updatedModel = ScheduleModel(
                  id: target.id,
                  title: newTitle,
                  scheduledTime: newTime,
                  note: target.note,
                  notificationId: target.notificationId,
                  preAlarmMinutes: target.preAlarmMinutes,
                  preNotificationId: target.preNotificationId,
                );
                await DatabaseService.insert(updatedModel);
                await NotificationService.scheduleNotification(
                  id: target.notificationId,
                  preId: target.preNotificationId,
                  title: newTitle,
                  body: target.note ?? newTitle,
                  scheduledTime: newTime,
                  preAlarmMinutes: target.preAlarmMinutes,
                );
              }
            }
          }
          _addBotMessage(geminiRes.displayText, type: hasCreate ? MessageType.scheduleCreated : MessageType.text);
        } else {
          _addBotMessage(geminiRes.displayText);
        }
        return;
      }

      debugPrint('Gemini Error: ${geminiRes.displayText}. Falling back to offline parser...');
    }

    setState(() => _isTyping = false);

    final isId = AiParser.isIndonesian(text);
    final lowerText = text.toLowerCase();

    // 1. Cek apakah user mau menghapus jadwal via chat
    final isDeleteIntent = RegExp(r'\b(hapus|delete|batal|cancel|remove|hilangkan|clear)\b').hasMatch(lowerText);
    if (isDeleteIntent) {
      final upcoming = await DatabaseService.getUpcoming();
      String targetKeyword = lowerText
          .replaceAll(RegExp(r'\b(hapus|delete|batal|cancel|remove|hilangkan|clear|jadwal|reminder|acara|event|saya|gw|gue|my|the)\b'), '')
          .trim();

      if (targetKeyword.isEmpty) {
        _addBotMessage(isId
            ? 'Mau hapus jadwal yang mana bro? Coba ketik "hapus [nama jadwal]" ya.'
            : 'Which schedule do you want to delete? Try typing "delete [schedule name]".');
        return;
      }

      ScheduleModel? match;
      for (final s in upcoming) {
        if (s.title.toLowerCase().contains(targetKeyword)) {
          match = s;
          break;
        }
      }

      if (match != null) {
        await DatabaseService.delete(match.id);
        await NotificationService.cancel(match.notificationId);
        _addBotMessage(isId
            ? 'Siap! Jadwal "${match.title}" buat tanggal ${DateFormat('d MMM yyyy, HH:mm').format(match.scheduledTime)} udah berhasil gw hapus ya.'
            : 'Got it! Schedule "${match.title}" for ${DateFormat('d MMM yyyy, HH:mm').format(match.scheduledTime)} has been successfully deleted!');
      } else {
        _addBotMessage(isId
            ? 'Aduh, gw cari-cari jadwal dengan kata kunci "$targetKeyword" ga ketemu nih. Coba cek ejaan atau ketik "lihat jadwal" buat pastiin.'
            : 'Sorry, I couldn\'t find any schedule matching "$targetKeyword". Try typing "list schedule" to check.');
      }
      return;
    }

    // 2. Cek apakah user mau mengganti/reschedule jadwal via chat
    final isRescheduleIntent = RegExp(r'\b(ganti|pindah|ubah|reschedule|change|move)\b').hasMatch(lowerText);
    if (isRescheduleIntent) {
      final allSchedules = await DatabaseService.getAll();
      final newScheduleData = AiParser.extractSchedule(text);
      if (newScheduleData == null) {
        _addBotMessage(isId
            ? 'Jam atau tanggal barunya kurang jelas nih. Coba ketik "ganti jadwal [nama] jadi [waktu]"'
            : 'I couldn\'t understand the new time. Try: "change [name] to [time]".');
        return;
      }

      String cleanedForTitle = lowerText
          .replaceAll(RegExp(r'\b(ganti|pindah|ubah|reschedule|change|move|jadwal|reminder|acara|event|saya|gw|gue|my|the)\b'), '')
          .replaceAll(RegExp(r'\b(jadi|ke|to|into|at|@|jam|pukul)\b'), '')
          .trim();

      final extractedNewTitle = newScheduleData.title.toLowerCase();
      cleanedForTitle = cleanedForTitle.replaceAll(extractedNewTitle, '').trim();
      cleanedForTitle = cleanedForTitle.replaceAll(RegExp(r'\b\d{1,2}(?:[:.]\d{2})?\b'), '').trim();
      cleanedForTitle = cleanedForTitle.replaceAll(RegExp(r'\b(?:am|pm|pagi|siang|sore|malam|malem|besok|lusa|hari ini)\b'), '').trim();
      cleanedForTitle = cleanedForTitle.replaceAll(RegExp(r'\s{2,}'), ' ').trim();

      if (cleanedForTitle.isEmpty) {
        cleanedForTitle = extractedNewTitle;
      }

      ScheduleModel? match;
      for (final s in allSchedules) {
        if (s.title.toLowerCase().contains(cleanedForTitle) || cleanedForTitle.contains(s.title.toLowerCase())) {
          match = s;
          break;
        }
      }

      if (match != null) {
        bool isConflict = false;
        String conflictTitle = '';
        for (final s in allSchedules) {
          if (s.id == match.id) continue;
          final diff = s.scheduledTime.difference(newScheduleData.scheduledTime).inMinutes.abs();
          if (diff < 1) {
            isConflict = true;
            conflictTitle = s.title;
            break;
          }
        }

        if (isConflict) {
          _addBotMessage(isId
              ? 'Gagal mindahin jadwal, bro! Soalnya jam segitu bentrok sama jadwal "$conflictTitle". Hapus dulu jadwal "$conflictTitle" atau pilih jam lain ya!'
              : 'Rescheduling failed! That time conflicts with "$conflictTitle". Please delete "$conflictTitle" or choose another time!');
          return;
        }

        final oldNote = match.note;
        await DatabaseService.delete(match.id);
        await NotificationService.cancel(match.notificationId);

        final updatedModel = ScheduleModel(
          id: match.id,
          title: match.title,
          scheduledTime: newScheduleData.scheduledTime,
          note: oldNote,
          notificationId: match.notificationId,
          preAlarmMinutes: match.preAlarmMinutes,
          preNotificationId: match.preNotificationId,
        );
        await DatabaseService.insert(updatedModel);
        await NotificationService.scheduleNotification(
          id: match.notificationId,
          preId: match.preNotificationId,
          title: match.title,
          body: oldNote ?? match.title,
          scheduledTime: newScheduleData.scheduledTime,
          preAlarmMinutes: match.preAlarmMinutes,
        );

        _addBotMessage(isId
            ? 'Sip! Jadwal "${match.title}" berhasil gw pindahin ke tanggal ${DateFormat('d MMM yyyy, HH:mm').format(newScheduleData.scheduledTime)} ya!'
            : 'Got it! Schedule "${match.title}" has been successfully moved to ${DateFormat('d MMM yyyy, HH:mm').format(newScheduleData.scheduledTime)}!');
      } else {
        _addBotMessage(isId
            ? 'Gw ga nemu jadwal bernama "$cleanedForTitle" buat dipindahin. Coba cek ejaan atau ketik "lihat jadwal".'
            : 'I couldn\'t find any schedule named "$cleanedForTitle" to reschedule. Try typing "list schedule" to check.');
      }
      return;
    }

    // 3. Ekstrak jadwal baru
    final schedule = AiParser.extractSchedule(text);

    if (schedule != null) {
      final upcoming = await DatabaseService.getUpcoming();
      bool isConflict = false;
      String conflictTitle = '';
      for (final s in upcoming) {
        final diff = s.scheduledTime.difference(schedule.scheduledTime).inMinutes.abs();
        if (diff < 1) {
          isConflict = true;
          conflictTitle = s.title;
          break;
        }
      }

      if (isConflict) {
        _addBotMessage(isId
            ? 'Waduh, ga bisa dibikinin bro! Soalnya jam segitu bentrok sama jadwal "$conflictTitle". Hapus dulu jadwal "$conflictTitle" kalau mau ganti, atau ketik "ganti jadwal $conflictTitle jadi [jam baru]" buat mindahin.'
            : 'Hold on, I can\'t schedule that! It conflicts with "$conflictTitle". Delete "$conflictTitle" first to replace it, or type "change $conflictTitle to [new time]".');
        return;
      }

      final notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final preMins = schedule.preAlarmMinutes ?? await SettingsService.getPreAlarmMinutes();
      final preNotifId = preMins > 0 ? notifId + 100000 : null;

      final model = ScheduleModel(
        id: notifId,
        title: schedule.title,
        scheduledTime: schedule.scheduledTime,
        notificationId: notifId,
        preAlarmMinutes: preMins,
        preNotificationId: preNotifId,
      );
      await DatabaseService.insert(model);
      await NotificationService.scheduleNotification(
        id: notifId,
        preId: preNotifId,
        title: schedule.title,
        body: 'Waktunya: ${DateFormat('HH:mm').format(schedule.scheduledTime)}',
        scheduledTime: schedule.scheduledTime,
        preAlarmMinutes: preMins,
      );

      final uName = await SettingsService.getUserName();
      final uTone = await SettingsService.getAiTone();
      String response = AiParser.generateResponse(
        userText: text, isId: isId, schedule: schedule, userName: uName, aiTone: uTone
      );
      _addBotMessage(response, type: MessageType.scheduleCreated);
    } else {
      final uName = await SettingsService.getUserName();
      final uTone = await SettingsService.getAiTone();
      final response = AiParser.generateResponse(
        userText: text, isId: isId, schedule: null, userName: uName, aiTone: uTone
      );
      if (response == '__SHOW_SCHEDULES__') {
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScheduleListScreen()),
          );
        }
        _addBotMessage(isId ? 'Membuka jadwal...' : 'Opening schedules...');
      } else {
        _addBotMessage(response);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalaTokens.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (_, i) {
                  if (_isTyping && i == _messages.length) return _buildTypingIndicator();
                  return CalaReveal(
                    delay: CalaTokens.stagger * (i % 4),
                    child: _buildBubble(_messages[i]),
                  );
                },
              ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Row(
            children: [
              _buildMark(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CalaEyebrow('Cala Group'),
                    const SizedBox(height: 5),
                    Text('Asisten Jadwal', style: CalaType.title.copyWith(fontSize: 18)),
                  ],
                ),
              ),
              _headerAction(Icons.calendar_today_outlined, 'Jadwal', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ScheduleListScreen()),
                );
              }),
              const SizedBox(width: 8),
              _headerAction(Icons.tune_rounded, 'Pengaturan', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              }),
              const SizedBox(width: 8),
              _buildAccountMenu(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: StreamBuilder<bool>(
            stream: ConnectivityService.onlineStream,
            builder: (context, snapshot) {
              final isOnline = snapshot.data ?? false;
              return CalaStatusMark(
                label: isOnline ? 'Online · AI aktif' : 'Offline · parser lokal',
                active: isOnline,
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        const CalaHairline(),
      ],
    );
  }

  Widget _buildMark() {
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CalaTokens.surface,
        border: Border.all(color: CalaTokens.hairlineStrong),
      ),
      child: ClipOval(
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.35, 0.60, 0.05, 0, 6,
            0.35, 0.60, 0.05, 0, 6,
            0.35, 0.60, 0.05, 0, 6,
            0, 0, 0, 1, 0,
          ]),
          child: Image.asset('logo.png', fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _buildAccountMenu() {
    final session = AuthService.session;
    return PopupMenuButton<String>(
      tooltip: 'Akun',
      color: CalaTokens.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        if (value == 'admin') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminScreen()),
          );
          return;
        }
        if (value == 'logout') {
          await AuthService.logout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            session?.username ?? '-',
            style: CalaType.bodyStrong,
          ),
        ),
        if (session?.isAdmin ?? false)
          const PopupMenuItem<String>(
            value: 'admin',
            child: Text('Kelola pengguna'),
          ),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Text('Keluar'),
        ),
      ],
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: CalaTokens.hairline),
        ),
        child: const Icon(
          Icons.account_circle_outlined,
          size: 17,
          color: CalaTokens.textSecondary,
        ),
      ),
    );
  }

  Widget _headerAction(IconData icon, String label, VoidCallback onTap) {    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: CalaTokens.hairline),
          ),
          child: Icon(icon, size: 17, color: CalaTokens.textSecondary),
        ),
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg) {
    final isUser = msg.sender == MessageSender.user;
    final isCreated = msg.type == MessageType.scheduleCreated;
    final timeLabel = DateFormat('HH:mm').format(msg.time);

    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
          decoration: const BoxDecoration(
            color: CalaTokens.textPrimary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.text,
                style: CalaType.bodyStrong.copyWith(color: CalaTokens.ink),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  timeLabel,
                  style: CalaType.caption.copyWith(
                    color: CalaTokens.ink.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.only(left: 14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: CalaTokens.hairline)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCreated) ...[
              Row(
                children: [
                  const Icon(Icons.check_rounded, size: 14, color: CalaTokens.textSecondary),
                  const SizedBox(width: 6),
                  Text('TERJADWAL', style: CalaType.eyebrow.copyWith(color: CalaTokens.textSecondary)),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(msg.text, style: CalaType.body.copyWith(color: CalaTokens.textPrimary)),
            const SizedBox(height: 6),
            Text(timeLabel, style: CalaType.caption),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.only(left: 14),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: CalaTokens.hairline)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) => _dot(i)),
        ),
      ),
    );
  }

  Widget _dot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 600 + index * 200),
      builder: (_, v, __) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: CalaTokens.textTertiary.withValues(alpha: 0.3 + v * 0.5),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: CalaTokens.hairline)),
      ),
      child: Row(
        children: [
          _circleAction(
            icon: Icons.add_rounded,
            label: 'Tambah jadwal manual',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddScheduleScreen()),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: CalaTokens.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: CalaTokens.hairline),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _controller,
                style: CalaType.bodyStrong,
                cursorColor: CalaTokens.textPrimary,
                decoration: const InputDecoration(
                  hintText: 'Ketik jadwal lo...',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 15),
                ),
                onSubmitted: (_) => _handleSend(),
                textInputAction: TextInputAction.send,
                enabled: true,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _circleAction(
            icon: Icons.arrow_upward_rounded,
            label: 'Kirim',
            filled: true,
            onTap: _handleSend,
          ),
        ],
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? CalaTokens.textPrimary : Colors.transparent,
            border: Border.all(
              color: filled ? CalaTokens.textPrimary : CalaTokens.hairlineStrong,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: filled ? CalaTokens.ink : CalaTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
