import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  String _aiTone = 'casual';
  int _preAlarmMinutes = 5;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final name = await SettingsService.getUserName();
    final tone = await SettingsService.getAiTone();
    final preAlarm = await SettingsService.getPreAlarmMinutes();
    setState(() {
      _nameController.text = name;
      _aiTone = tone;
      _preAlarmMinutes = preAlarm;
    });
  }

  Future<void> _saveSettings() async {
    await SettingsService.setUserName(_nameController.text.trim());
    await SettingsService.setAiTone(_aiTone);
    await SettingsService.setPreAlarmMinutes(_preAlarmMinutes);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan berhasil disimpan')),
      );
      Navigator.pop(context, true);
    }
  }

  Future<void> _deleteAllSchedules() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Jadwal?'),
        content: const Text(
          'Semua jadwal dan alarm yang aktif akan dihapus permanen. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: CalaTokens.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseService.deleteAll();
      await NotificationService.cancelAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua jadwal telah dihapus')),
        );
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
            const CalaPageHeader(eyebrow: 'Umum', title: 'Pengaturan'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CalaSectionHeader(
                      eyebrow: 'Personalisasi',
                      title: 'Asisten AI',
                    ),
                    const SizedBox(height: 22),
                    _label('Nama panggilan (opsional)'),
                    const SizedBox(height: 8),
                    CalaField(
                      controller: _nameController,
                      hint: 'Biar AI kenal sama lo (misal: Bro)',
                    ),
                    const SizedBox(height: 22),
                    _label('Gaya bahasa AI'),
                    const SizedBox(height: 8),
                    CalaSelect<String>(
                      value: _aiTone,
                      items: const [
                        DropdownMenuItem(value: 'casual', child: Text('Santai / gaul')),
                        DropdownMenuItem(value: 'formal', child: Text('Formal / sopan')),
                        DropdownMenuItem(value: 'robot', child: Text('Singkat / robot')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _aiTone = val);
                      },
                    ),
                    const SizedBox(height: 38),
                    const CalaHairline(),
                    const SizedBox(height: 38),
                    const CalaSectionHeader(
                      eyebrow: 'Alarm',
                      title: 'Notifikasi',
                    ),
                    const SizedBox(height: 22),
                    _label('Default waktu pre-alarm'),
                    const SizedBox(height: 8),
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
                      label: 'Simpan Pengaturan',
                      onPressed: _saveSettings,
                    ),
                    const SizedBox(height: 48),
                    const CalaSectionHeader(
                      eyebrow: 'Zona berbahaya',
                      title: 'Hapus Semua',
                    ),
                    const SizedBox(height: 18),
                    CalaGhostButton(
                      label: 'Hapus Semua Jadwal',
                      icon: Icons.delete_forever_outlined,
                      danger: true,
                      onPressed: _deleteAllSchedules,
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

  Widget _label(String text) => Text(
        text,
        style: CalaType.caption.copyWith(
          color: CalaTokens.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      );
}
