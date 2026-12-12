import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../widgets/widgets.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.state});

  final AppState state;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<AttendanceRecord>> _future = _load();

  Future<List<AttendanceRecord>> _load() {
    final now = DateTime.now();
    final month = DateFormat('yyyy-MM').format(now);
    return widget.state.repo.attendanceHistory(month: month);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Absensi'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _future = _load()),
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyState(
              icon: Icons.cloud_off,
              title: 'Gagal mengambil riwayat absensi',
              subtitle: '${snap.error}',
            );
          }
          final items = snap.data ?? const <AttendanceRecord>[];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Belum ada riwayat absensi',
              subtitle: 'Riwayat absensi bulan ini akan tampil di sini.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final r = items[i];
              final late = r.status.toLowerCase().contains('lambat');
              return Card(
                child: ListTile(
                  leading: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('dd').format(r.date),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      Text(
                        DateFormat('MMM', 'id').format(r.date),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF7C8B87),
                        ),
                      ),
                    ],
                  ),
                  title: Text(
                    r.type,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${r.time}${r.location != null ? ' • ${r.location}' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: StatusChip(
                    label: r.status,
                    color: late ? AppTheme.accent : AppTheme.primary,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
