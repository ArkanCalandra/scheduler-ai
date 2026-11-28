import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../models/schedule_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';

class AddScheduleScreen extends StatefulWidget {
  const AddScheduleScreen({super.key});

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(hours: 1));
  bool _saving = false;
  int _preAlarmMinutes = 5;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final defaultMins = await SettingsService.getPreAlarmMinutes();
    setState(() {
      _preAlarmMinutes = defaultMins;
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: CalaTokens.textPrimary,
            onPrimary: CalaTokens.ink,
            surface: CalaTokens.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (d != null) {
      setState(() => _selectedDate = DateTime(
            d.year, d.month, d.day,
            _selectedDate.hour, _selectedDate.minute,
          ));
    }
  }

  Future<void> _pickTime() async {
    DateTime tempTime = _selectedDate;
    await showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Container(
        height: 300,
        color: CalaTokens.surface,
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: CalaTokens.hairline)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const CalaEyebrow('Pilih Jam'),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: const Text(
                      'Selesai',
                      style: TextStyle(
                        color: CalaTokens.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  brightness: Brightness.dark,
                  textTheme: CupertinoTextThemeData(
                    dateTimePickerTextStyle: TextStyle(color: Colors.white, fontSize: 22),
                  ),
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: _selectedDate,
                  use24hFormat: true,
                  onDateTimeChanged: (DateTime newTime) {
                    tempTime = newTime;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
    setState(() => _selectedDate = DateTime(
      _selectedDate.year, _selectedDate.month, _selectedDate.day,
      tempTime.hour, tempTime.minute,
    ));
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul tidak boleh kosong')),
      );
      return;
    }
    if (_selectedDate.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waktu sudah lewat, pilih waktu lain')),
      );
      return;
    }

    final existing = await DatabaseService.getUpcoming();
    for (final s in existing) {
      if (s.scheduledTime.year == _selectedDate.year &&
          s.scheduledTime.month == _selectedDate.month &&
          s.scheduledTime.day == _selectedDate.day &&
          s.scheduledTime.hour == _selectedDate.hour &&
          s.scheduledTime.minute == _selectedDate.minute) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Waktu Bentrok'),
              content: Text(
                'Jam segini udah ada jadwal "${s.title}". Silakan pilih menit atau jam lain ya!',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        }
        return;
      }
    }

    setState(() => _saving = true);
    final notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final preNotifId = _preAlarmMinutes > 0 ? notifId + 100000 : null;

    final model = ScheduleModel(
      id: notifId,
      title: _titleController.text.trim(),
      scheduledTime: _selectedDate,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      notificationId: notifId,
      preAlarmMinutes: _preAlarmMinutes,
      preNotificationId: preNotifId,
    );
    await DatabaseService.insert(model);
    await NotificationService.scheduleNotification(
      id: notifId,
      preId: preNotifId,
      title: model.title,
      body: model.note ?? model.title,
      scheduledTime: model.scheduledTime,
      preAlarmMinutes: model.preAlarmMinutes,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Jadwal "${model.title}" berhasil dibuat')),
      );
      Navigator.pop(context, model);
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
            const CalaPageHeader(eyebrow: 'Jadwal', title: 'Tambah Jadwal'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CalaEyebrow('Detail'),
                    const SizedBox(height: 14),
                    CalaField(
                      controller: _titleController,
                      hint: 'Contoh: Meeting, Dokter, Gym...',
                    ),
                    const SizedBox(height: 22),
                    CalaField(
                      controller: _noteController,
                      hint: 'Catatan tambahan (opsional)',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 34),
                    const CalaEyebrow('Waktu'),
                    const SizedBox(height: 14),
                    _dateTimeRow(
                      label: 'Tanggal',
                      value: DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDate,
                    ),
                    const SizedBox(height: 18),
                    _dateTimeRow(
                      label: 'Jam',
                      value: DateFormat('HH:mm').format(_selectedDate),
                      icon: Icons.access_time_rounded,
                      onTap: _pickTime,
                    ),
                    const SizedBox(height: 34),
                    const CalaEyebrow('Pengingat'),
                    const SizedBox(height: 14),
                    CalaSelect<int>(
                      value: _preAlarmMinutes,
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Tepat waktu (0 menit)')),
                        DropdownMenuItem(value: 5, child: Text('5 menit sebelumnya')),
                        DropdownMenuItem(value: 15, child: Text('15 menit sebelumnya')),
                        DropdownMenuItem(value: 30, child: Text('30 menit sebelumnya')),
                        DropdownMenuItem(value: 60, child: Text('1 jam sebelumnya')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _preAlarmMinutes = val);
                      },
                    ),
                    const SizedBox(height: 40),
                    CalaPrimaryButton(
                      label: 'Simpan Reminder',
                      busy: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateTimeRow({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CalaEyebrow(label),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: CalaTokens.hairline)),
            ),
            child: Row(
              children: [
                Icon(icon, color: CalaTokens.textTertiary, size: 16),
                const SizedBox(width: 10),
                Expanded(child: Text(value, style: CalaType.bodyStrong)),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: CalaTokens.textTertiary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
