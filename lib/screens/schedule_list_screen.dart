import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/schedule_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/cala_tokens.dart';
import '../widgets/cala_ui.dart';
import '../widgets/cala_reveal.dart';

class ScheduleListScreen extends StatefulWidget {
  const ScheduleListScreen({super.key});

  @override
  State<ScheduleListScreen> createState() => _ScheduleListScreenState();
}

class _ScheduleListScreenState extends State<ScheduleListScreen> {
  List<ScheduleModel> _upcoming = [];
  List<ScheduleModel> _past = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await DatabaseService.getAll();
    final now = DateTime.now();
    if (mounted) {
      setState(() {
        _upcoming = data.where((s) => s.scheduledTime.isAfter(now)).toList();
        _past = data.where((s) => !s.scheduledTime.isAfter(now)).toList();
        // Sort upcoming: nearest first
        _upcoming.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
        // Sort past: most recent first
        _past.sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
      });
    }
  }

  Future<void> _delete(ScheduleModel s) async {
    await NotificationService.cancel(s.notificationId);
    await DatabaseService.delete(s.id);
    await _load();
  }

  Future<void> _deleteAll() async {
    await NotificationService.cancelAll();
    await DatabaseService.deleteAll();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: CalaTokens.bg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              CalaPageHeader(
                eyebrow: 'Jadwal',
                title: 'Daftar Jadwal',
                actions: [
                  if (_upcoming.isNotEmpty || _past.isNotEmpty)
                    Semantics(
                      button: true,
                      label: 'Hapus semua',
                      child: InkWell(
                        onTap: _confirmDeleteAll,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: CalaTokens.hairline),
                          ),
                          child: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 17,
                            color: CalaTokens.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const TabBar(
                indicatorSize: TabBarIndicatorSize.label,
                tabs: [
                  Tab(text: 'MENDATANG'),
                  Tab(text: 'TERLEWAT'),
                ],
              ),
              const CalaHairline(),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildList(_upcoming, isPastTab: false),
                    _buildList(_past, isPastTab: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<ScheduleModel> list, {required bool isPastTab}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CalaEyebrow('Kosong'),
            const SizedBox(height: 10),
            Text(
              isPastTab ? 'Belum ada jadwal yang terlewat' : 'Belum ada reminder mendatang',
              style: CalaType.body,
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: list.length,
      separatorBuilder: (_, __) => const CalaHairline(indent: 76),
      itemBuilder: (_, i) {
        return CalaReveal(
          delay: CalaTokens.stagger * (i % 5),
          child: _buildRow(list[i], isPast: isPastTab),
        );
      },
    );
  }

  Widget _buildRow(ScheduleModel s, {required bool isPast}) {
    final now = DateTime.now();
    final diff = s.scheduledTime.difference(now);
    final titleColor = isPast ? CalaTokens.textTertiary : CalaTokens.textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('d MMM').format(s.scheduledTime).toUpperCase(),
                  style: CalaType.eyebrow.copyWith(
                    color: isPast ? CalaTokens.textTertiary : CalaTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('HH:mm').format(s.scheduledTime),
                  style: CalaType.title.copyWith(
                    fontSize: 17,
                    color: titleColor,
                    decoration: isPast ? TextDecoration.lineThrough : null,
                    decorationColor: CalaTokens.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: CalaType.bodyStrong.copyWith(
                    color: titleColor,
                    decoration: isPast ? TextDecoration.lineThrough : null,
                    decorationColor: CalaTokens.textTertiary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatDiff(diff, isPast),
                  style: CalaType.caption.copyWith(
                    color: isPast ? CalaTokens.textTertiary : CalaTokens.textSecondary,
                  ),
                ),
                if (s.note != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    s.note!,
                    style: CalaType.caption.copyWith(color: CalaTokens.textTertiary),
                  ),
                ],
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Hapus ${s.title}',
            child: InkWell(
              onTap: () => _confirmDelete(s),
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.only(left: 12),
                child: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: CalaTokens.textTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDiff(Duration d, bool isPast) {
    if (isPast) {
      return 'Sudah lewat';
    }
    if (d.inDays > 0) return 'dalam ${d.inDays} hari';
    if (d.inHours > 0) return 'dalam ${d.inHours} jam';
    if (d.inMinutes > 0) return 'dalam ${d.inMinutes} menit';
    return 'sebentar lagi';
  }

  void _confirmDelete(ScheduleModel s) => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Hapus reminder?'),
          content: Text('"${s.title}"'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _delete(s);
              },
              style: TextButton.styleFrom(foregroundColor: CalaTokens.danger),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );

  void _confirmDeleteAll() => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Hapus semua?'),
          content: const Text('Semua reminder akan dihapus.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteAll();
              },
              style: TextButton.styleFrom(foregroundColor: CalaTokens.danger),
              child: const Text('Hapus Semua'),
            ),
          ],
        ),
      );
}
