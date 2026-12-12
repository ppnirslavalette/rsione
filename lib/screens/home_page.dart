import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../widgets/widgets.dart';
import 'attendance_page.dart';
import 'history_page.dart';
import 'profile_page.dart';
import 'schedule_page.dart';
import 'voucher_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});

  final AppState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  Future<Map<String, dynamic>>? _today;

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  void _loadToday() {
    _today = widget.state.repo.todayAttendance();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(
        state: widget.state,
        todayFuture: _today,
        onRefresh: () => setState(_loadToday),
        onOpenTab: (i) => setState(() => _index = i),
      ),
      HistoryPage(state: widget.state),
      AttendancePage(state: widget.state),
      SchedulePage(state: widget.state),
      ProfilePage(state: widget.state),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (widget.state.isDemo) const DemoBanner(),
            Expanded(
              child: IndexedStack(index: _index, children: pages),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.fingerprint),
            selectedIcon: Icon(Icons.fingerprint),
            label: 'Absensi',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Jadwal',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({
    required this.state,
    required this.todayFuture,
    required this.onRefresh,
    required this.onOpenTab,
  });

  final AppState state;
  final Future<Map<String, dynamic>>? todayFuture;
  final VoidCallback onRefresh;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final profile = state.profile;
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              const BrandMark(size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang${profile != null ? ',' : ''}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF75847F),
                      ),
                    ),
                    Text(
                      profile?.name ?? 'Pegawai',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                tooltip: 'Muat ulang',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<Map<String, dynamic>>(
            future: todayFuture,
            builder: (context, snap) {
              final data = snap.data ?? const <String, dynamic>{};
              final statusHari =
                  '${data['status_hari'] ?? data['status'] ?? '—'}';
              final shift = '${data['nama_shift'] ?? 'Belum ada jadwal'}';
              final masuk = '${data['jam_masuk'] ?? '--:--'}';
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primary, AppTheme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status absensi hari ini',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            statusHari,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          masuk,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      shift,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => onOpenTab(2),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.primary,
                            ),
                            child: const Text('Ambil Absensi'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'Ringkasan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InfoCard(
                  icon: Icons.apartment,
                  title: 'Unit',
                  value: state.profile?.unit ?? '-',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoCard(
                  icon: Icons.badge_outlined,
                  title: 'ID Pegawai',
                  value: state.profile?.employeeId ?? '-',
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Menu',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.5,
            children: [
              _MenuTile(
                icon: Icons.event_note,
                label: 'Jadwal Kerja',
                onTap: () => onOpenTab(3),
              ),
              _MenuTile(
                icon: Icons.work_outline,
                label: 'Dinas Luar',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DutyPage(state: state),
                  ),
                ),
              ),
              _MenuTile(
                icon: Icons.confirmation_num_outlined,
                label: 'Voucher',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VoucherPage(state: state),
                  ),
                ),
              ),
              _MenuTile(
                icon: Icons.history,
                label: 'Riwayat Absensi',
                onTap: () => onOpenTab(1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppTheme.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Halaman penugasan dinas.
class DutyPage extends StatefulWidget {
  const DutyPage({super.key, required this.state});
  final AppState state;

  @override
  State<DutyPage> createState() => _DutyPageState();
}

class _DutyPageState extends State<DutyPage> {
  late final Future<List<dynamic>> _future = widget.state.repo
      .dutyAssignments();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Penugasan & Dinas Luar')),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyState(
              icon: Icons.cloud_off,
              title: 'Gagal memuat penugasan',
              subtitle: '${snap.error}',
            );
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.work_off_outlined,
              title: 'Tidak ada penugasan aktif',
              subtitle: 'Penugasan yang diberikan akan muncul di sini.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final d = items[i];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE7F2EF),
                    child: Icon(
                      Icons.assignment_outlined,
                      color: AppTheme.primary,
                    ),
                  ),
                  title: Text(
                    d.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${d.destination}\n${d.dateRange}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  isThreeLine: true,
                  trailing: StatusChip(label: '${d.status}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
