import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _busy = false;
  String? _error;
  String? _notice;

  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _seedData = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final users = await ApiService.listUsers();
      if (mounted) setState(() => _users = users);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _run(Future<void> Function() action, String message) async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
      setState(() => _notice = message);
      await _refresh();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createUser() async {
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = 'Username dan password wajib diisi.');
      return;
    }
    await _run(() async {
      await ApiService.createUser(
        username: username,
        password: password,
        seedData: _seedData,
      );
      _username.clear();
      _password.clear();
      setState(() => _seedData = false);
    }, 'User $username dibuat.');
  }

  Future<void> _changePassword(String username) async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CalaTokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Password baru', style: CalaType.title.copyWith(fontSize: 18)),
        content: TextField(
          controller: controller,
          obscureText: true,
          style: CalaType.bodyStrong,
          decoration: const InputDecoration(hintText: 'password baru'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: CalaType.body),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Simpan', style: CalaType.bodyStrong),
          ),
        ],
      ),
    );
    if (password == null || password.isEmpty) return;
    await _run(
      () => ApiService.updateUser(username, password: password),
      'Password $username diperbarui.',
    );
  }

  Future<void> _deleteUser(String username) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CalaTokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Hapus user', style: CalaType.title.copyWith(fontSize: 18)),
        content: Text(
          'User $username beserta seluruh datanya akan dihapus.',
          style: CalaType.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: CalaType.body),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus', style: CalaType.bodyStrong.copyWith(color: CalaTokens.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => ApiService.deleteUser(username), 'User $username dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalaTokens.bg,
      appBar: AppBar(
        backgroundColor: CalaTokens.bg,
        elevation: 0,
        title: Text('Kelola pengguna', style: CalaType.title.copyWith(fontSize: 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const CalaEyebrow('Tambah user'),
            const SizedBox(height: 12),
            CalaField(controller: _username, hint: 'username'),
            const SizedBox(height: 10),
            CalaField(controller: _password, hint: 'password'),
            const SizedBox(height: 12),
            Row(
              children: [
                Checkbox(
                  value: _seedData,
                  onChanged: (v) => setState(() => _seedData = v ?? false),
                  activeColor: CalaTokens.textPrimary,
                  checkColor: CalaTokens.ink,
                ),
                const Text('isi data dummy', style: CalaType.body),
              ],
            ),
            const SizedBox(height: 6),
            CalaPrimaryButton(
              label: 'Tambah user',
              busy: _busy,
              onPressed: _createUser,
            ),
            const SizedBox(height: 28),
            const CalaHairline(),
            const SizedBox(height: 18),
            const CalaEyebrow('Pengguna terdaftar'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: CalaType.body.copyWith(color: CalaTokens.danger)),
            ],
            if (_notice != null) ...[
              const SizedBox(height: 12),
              Text(_notice!, style: CalaType.body),
            ],
            const SizedBox(height: 12),
            ..._users.map(_buildUserCard),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final username = user['username'] as String;
    final role = user['role'] as String? ?? 'user';
    final active = user['active'] != false;
    final devices = (user['devices'] as List?) ?? const [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CalaTokens.surface,
        border: Border.all(color: CalaTokens.hairline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(username, style: CalaType.bodyStrong),
              Text('$role · ${active ? 'aktif' : 'nonaktif'}',
                  style: CalaType.caption),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            devices.isEmpty
                ? 'Belum ada perangkat'
                : 'Perangkat: ${devices.map((d) => d['name']).join(', ')}',
            style: CalaType.caption,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionChip(label: 'Ganti password', onTap: () => _changePassword(username)),
              _ActionChip(
                label: role == 'admin' ? 'Jadikan user' : 'Jadikan admin',
                onTap: () => _run(
                  () => ApiService.updateUser(username, role: role == 'admin' ? 'user' : 'admin'),
                  'Role $username diperbarui.',
                ),
              ),
              _ActionChip(
                label: 'Reset perangkat',
                onTap: () => _run(
                  () => ApiService.updateUser(username, resetDevices: true),
                  'Perangkat $username dilepas.',
                ),
              ),
              _ActionChip(
                label: 'Reset data',
                onTap: () => _run(() async {
                  await ApiService.resetData(username, 'scheduler');
                  await ApiService.resetData(username, 'finance');
                }, 'Data $username direset.'),
              ),
              _ActionChip(
                label: 'Hapus',
                danger: true,
                onTap: () => _deleteUser(username),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.label, required this.onTap, this.danger = false});

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? CalaTokens.danger : CalaTokens.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(
            color: danger
                ? CalaTokens.danger.withValues(alpha: 0.45)
                : CalaTokens.hairlineStrong,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label, style: CalaType.caption.copyWith(color: color)),
      ),
    );
  }
}
