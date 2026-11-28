import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'services/notification_service.dart';
import 'services/database_service.dart';
import 'services/gemini_service.dart';
import 'services/background_service.dart';
import 'services/settings_service.dart';
import 'services/auth_service.dart';
import 'services/sync_service.dart';
import 'screens/chat_screen.dart';
import 'screens/login_screen.dart';
import 'theme/cala_tokens.dart';
import 'widgets/cala_ambient.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  // Pakai local timezone dari device langsung
  final now = DateTime.now();
  final offset = now.timeZoneOffset;
  // Cari timezone yang cocok dengan offset device
  final locations = tz.timeZoneDatabase.locations;
  tz.Location? matchedLocation;
  for (final loc in locations.values) {
    final tzNow = tz.TZDateTime.now(loc);
    if (tzNow.timeZoneOffset == offset) {
      matchedLocation = loc;
      break;
    }
  }
  tz.setLocalLocation(matchedLocation ?? tz.getLocation('UTC'));
  await NotificationService.init();
  await DatabaseService.init();

  // Setiap perubahan data lokal langsung disinkronkan ke backend.
  DatabaseService.onChanged = SyncService.schedulePush;
  SettingsService.onChanged = SyncService.schedulePush;

  if (!kIsWeb) {
    await BackgroundService.init();
  }

  // Pulihkan sesi login di perangkat ini.
  await AuthService.restore();

  GeminiService.init();
  runApp(const SchedulerApp());
}

class SchedulerApp extends StatefulWidget {
  const SchedulerApp({super.key});

  @override
  State<SchedulerApp> createState() => _SchedulerAppState();
}

class _SchedulerAppState extends State<SchedulerApp> {
  @override
  void initState() {
    super.initState();
    AuthService.sessionChanges.addListener(_handleSessionChange);
    if (AuthService.session != null) _syncAfterLogin();
  }

  @override
  void dispose() {
    AuthService.sessionChanges.removeListener(_handleSessionChange);
    super.dispose();
  }

  void _handleSessionChange() {
    if (!mounted) return;
    setState(() {});
    if (AuthService.session != null) {
      _syncAfterLogin();
    }
  }

  /// Tarik data dari server lalu pasang ulang pengingat di perangkat ini.
  Future<void> _syncAfterLogin() async {
    try {
      await SyncService.pull();
    } catch (e) {
      debugPrint('Sync pull gagal: $e');
    }
    if (kIsWeb) return;
    final upcoming = await DatabaseService.getUpcoming();
    for (final s in upcoming) {
      await NotificationService.scheduleNotification(
        id: s.notificationId,
        preId: s.preNotificationId,
        title: s.title,
        body: s.note ?? s.title,
        scheduledTime: s.scheduledTime,
        preAlarmMinutes: s.preAlarmMinutes,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AuthService.session;

    return MaterialApp(
      title: 'CALA Group',
      debugShowCheckedModeBanner: false,
      theme: buildCalaTheme(),
      home: session == null
          ? LoginScreen(
              onAuthenticated: (_) => setState(() {}),
            )
          : const ChatScreen(),
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null) child,
            const Positioned.fill(child: CalaAmbient()),
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: SafeArea(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '© CALA GROUP',
                        style: CalaType.caption.copyWith(
                          letterSpacing: 1.4,
                          color: CalaTokens.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
