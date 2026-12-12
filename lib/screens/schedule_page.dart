import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../widgets/widgets.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.state});

  final AppState state;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late String _period = DateFormat('yyyy-MM').format(DateTime.now());
  late Future<List<WorkShift>> _future = _load();

  Future<List<WorkShift>> _load() =>
      widget.state.repo.schedule(period: _period);

  void _shiftMonth(int delta) {
    final parts = _period.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) + delta);
    setState(() {
      _period = DateFormat('yyyy-MM').format(date);
      _future = _load();
    });
  }

  String get _monthLabel {
    final parts = _period.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]));
    return DateFormat('MMMM yyyy', 'id').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Kerja')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    _monthLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<WorkShift>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    title: 'Gagal memuat jadwal',
                    subtitle: '${snap.error}',
                  );
                }
                final items = snap.data ?? const <WorkShift>[];
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_note_outlined,
                    title: 'Belum ada jadwal pada periode ini',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final s = items[i];
                    final off = s.status.toUpperCase().contains('LIBUR');
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: off
                              ? const Color(0xFFF1F4F3)
                              : AppTheme.primary.withValues(alpha: 0.1),
                          child: Text(
                            DateFormat('dd').format(s.date),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: off
                                  ? const Color(0xFF7C8B87)
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          s.shift,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${DateFormat('EEEE, d MMM', 'id').format(s.date)} • ${s.start}–${s.end}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: StatusChip(
                          label: s.status,
                          color: off
                              ? const Color(0xFF7C8B87)
                              : AppTheme.primary,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
