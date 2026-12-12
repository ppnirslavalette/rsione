import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../widgets/widgets.dart';

class VoucherPage extends StatefulWidget {
  const VoucherPage({super.key, required this.state});

  final AppState state;

  @override
  State<VoucherPage> createState() => _VoucherPageState();
}

class _VoucherPageState extends State<VoucherPage> {
  late Future<List<VoucherItem>> _available = widget.state.repo.vouchers();
  late Future<List<VoucherItem>> _history = widget.state.repo.voucherHistory();
  String? _claimingId;

  Future<void> _claim(VoucherItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Klaim Voucher'),
        content: Text('Klaim ${item.name} di ${item.location}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Klaim'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _claimingId = item.id);
    try {
      final result = await widget.state.repo.claimVoucher(item.id);
      if (!mounted) return;
      _snack(
        '${result['message'] ?? 'Pengajuan klaim voucher berhasil dikirim.'}',
      );
      setState(() {
        _available = widget.state.repo.vouchers();
        _history = widget.state.repo.voucherHistory();
      });
    } catch (e) {
      if (mounted) _snack('Gagal klaim voucher: $e');
    } finally {
      if (mounted) setState(() => _claimingId = null);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Voucher'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tersedia'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _VoucherList(
              future: _available,
              emptyTitle: 'Tidak ada voucher tersedia',
              emptySubtitle:
                  'Voucher yang tersedia akan ditampilkan sesuai lokasi.',
              onClaim: _claim,
              claimingId: _claimingId,
            ),
            _VoucherList(
              future: _history,
              emptyTitle: 'Belum ada riwayat pengajuan voucher',
              onClaim: null,
              claimingId: null,
            ),
          ],
        ),
      ),
    );
  }
}

class _VoucherList extends StatelessWidget {
  const _VoucherList({
    required this.future,
    required this.emptyTitle,
    this.emptySubtitle,
    this.onClaim,
    this.claimingId,
  });

  final Future<List<VoucherItem>> future;
  final String emptyTitle;
  final String? emptySubtitle;
  final Future<void> Function(VoucherItem)? onClaim;
  final String? claimingId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<VoucherItem>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.cloud_off,
            title: 'Gagal mengambil data voucher',
            subtitle: '${snap.error}',
          );
        }
        final items = snap.data ?? const <VoucherItem>[];
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.confirmation_num_outlined,
            title: emptyTitle,
            subtitle: emptySubtitle,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final v = items[i];
            final busy = claimingId == v.id;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.restaurant_outlined,
                        color: Color(0xFF9A6A15),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${v.location} • Jumlah: ${v.quantity}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF6C7C78),
                            ),
                          ),
                          const SizedBox(height: 5),
                          StatusChip(label: v.status),
                        ],
                      ),
                    ),
                    if (onClaim != null)
                      FilledButton(
                        onPressed: busy ? null : () => onClaim!(v),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Klaim',
                                style: TextStyle(fontSize: 13),
                              ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
