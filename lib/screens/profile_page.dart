import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../widgets/widgets.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = state.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                    child: Text(
                      (p?.name.isNotEmpty ?? false)
                          ? p!.name.substring(0, 1).toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p?.name ?? '-',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p?.role ?? '-',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6C7C78),
                          ),
                        ),
                        const SizedBox(height: 6),
                        StatusChip(
                          label: state.isDemo ? 'Mode Demo' : 'Akun Produksi',
                          color: state.isDemo
                              ? AppTheme.accent
                              : AppTheme.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _Row(
                  icon: Icons.badge_outlined,
                  label: 'ID Pegawai',
                  value: p?.employeeId ?? '-',
                ),
                const Divider(height: 1, indent: 56),
                _Row(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: p?.email ?? '-',
                ),
                const Divider(height: 1, indent: 56),
                _Row(
                  icon: Icons.apartment_outlined,
                  label: 'Unit',
                  value: p?.unit ?? '-',
                ),
                const Divider(height: 1, indent: 56),
                _Row(
                  icon: Icons.verified_outlined,
                  label: 'Versi Aplikasi',
                  value: AppConfig.appVersion,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text(
                'Keluar',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Akhiri sesi di perangkat ini',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Konfirmasi Logout'),
                    content: const Text('Anda akan keluar dari aplikasi.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) await state.logout();
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Versi iOS dikembangkan ulang dari aplikasi Android RSL One. Fitur absensi wajah di '
            'versi ini memakai deteksi wajah dasar; anti-spoofing penuh memerlukan model khusus '
            'yang belum tersedia untuk iOS.',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF93A29E),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 20),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12.5, color: Color(0xFF6C7C78)),
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 190),
        child: Text(
          value,
          textAlign: TextAlign.right,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF23312D),
          ),
        ),
      ),
    );
  }
}
