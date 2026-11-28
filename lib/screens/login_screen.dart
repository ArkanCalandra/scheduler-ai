import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onAuthenticated});

  final void Function(AuthSession session) onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  late final TextEditingController _deviceName;

  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _deviceName = TextEditingController(text: AuthService.defaultDeviceName());
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final session = await AuthService.login(
        _username.text.trim(),
        _password.text,
        _deviceName.text.trim().isEmpty
            ? AuthService.defaultDeviceName()
            : _deviceName.text.trim(),
      );
      widget.onAuthenticated(session);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fill(String username, String password) {
    setState(() {
      _username.text = username;
      _password.text = password;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalaTokens.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CalaEyebrow('Cala Group · Scheduler'),
                  const SizedBox(height: 10),
                  Text('Asisten Jadwal', style: CalaType.display.copyWith(fontSize: 34)),
                  const SizedBox(height: 8),
                  const Text(
                    'Masuk dulu buat akses jadwal lo. Satu akun bisa dipakai di 3 perangkat, datanya sama.',
                    style: CalaType.body,
                  ),
                  const SizedBox(height: 28),
                  const CalaHairline(),
                  const SizedBox(height: 22),
                  CalaField(controller: _username, hint: 'username'),
                  const SizedBox(height: 12),
                  CalaField(controller: _password, hint: 'password'),
                  const SizedBox(height: 12),
                  CalaField(controller: _deviceName, hint: 'nama perangkat'),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: CalaTokens.danger.withValues(alpha: 0.45)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _error!,
                        style: CalaType.body.copyWith(color: CalaTokens.danger),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  CalaPrimaryButton(
                    label: 'Masuk',
                    busy: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 26),
                  const CalaHairline(),
                  const SizedBox(height: 18),
                  const CalaEyebrow('Akun demo'),
                  const SizedBox(height: 10),
                  _DemoHint(
                    title: 'guest / guest123',
                    subtitle: 'data jadwal bawaan',
                    onTap: () => _fill('guest', 'guest123'),
                  ),
                  const SizedBox(height: 8),
                  _DemoHint(
                    title: 'admin / admin123',
                    subtitle: 'kelola pengguna',
                    onTap: () => _fill('admin', 'admin123'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoHint extends StatelessWidget {
  const _DemoHint({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: CalaTokens.surface,
          border: Border.all(color: CalaTokens.hairline),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: CalaType.bodyStrong),
            Text(subtitle, style: CalaType.caption),
          ],
        ),
      ),
    );
  }
}
