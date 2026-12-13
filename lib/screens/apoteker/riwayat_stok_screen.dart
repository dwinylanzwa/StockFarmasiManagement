import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/transaksi_stok.dart';
import '../../providers/stok_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/transaksi_filter.dart';

class RiwayatStokScreen extends ConsumerStatefulWidget {
  const RiwayatStokScreen({super.key});

  @override
  ConsumerState<RiwayatStokScreen> createState() => _RiwayatStokScreenState();
}

class _RiwayatStokScreenState extends ConsumerState<RiwayatStokScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  TransaksiTipe? _tipe;
  bool _hanyaDiawasi = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(riwayatStokProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Stok')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Cari obat, petugas, alasan, atau lot',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _tipe == null,
                  onSelected: (_) => setState(() => _tipe = null),
                ),
                for (final tipe in TransaksiTipe.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(tipe.label),
                    selected: _tipe == tipe,
                    onSelected: (_) => setState(() => _tipe = tipe),
                  ),
                ],
                const SizedBox(width: 16),
                FilterChip(
                  label: const Text('Narkotika & psikotropika'),
                  selected: _hanyaDiawasi,
                  onSelected: (value) =>
                      setState(() => _hanyaDiawasi = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Gagal memuat riwayat.'),
                    TextButton(
                      onPressed: () => ref.invalidate(riwayatStokProvider),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
              data: (all) {
                if (all.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada riwayat. Transaksi stok yang dilakukan '
                        'mulai sekarang akan tercatat di sini.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                final filtered = TransaksiFilter.apply(
                  all,
                  query: _query,
                  tipe: _tipe,
                  hanyaDiawasi: _hanyaDiawasi,
                );
                if (filtered.isEmpty) {
                  return const Center(child: Text('Tidak ada transaksi.'));
                }
                return ListView.separated(
                  itemCount: filtered.length + 1,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    if (index == filtered.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Menampilkan hingga 200 transaksi terbaru.',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return _TransaksiTile(item: filtered[index]);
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

class _TransaksiTile extends StatelessWidget {
  const _TransaksiTile({required this.item});

  final TransaksiStok item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = switch (item.tipe) {
      TransaksiTipe.masuk => Icons.add_box_outlined,
      TransaksiTipe.keluar => Icons.outbox_outlined,
      TransaksiTipe.hapus => Icons.delete_outline,
    };

    return ExpansionTile(
      leading: Icon(
        icon,
        color: item.golongan.isControlled ? scheme.error : null,
      ),
      title: Text('${item.tipe.label}: ${item.jumlah} unit'),
      subtitle: Text(
        '${item.obatNama} • ${item.golongan.label}\n'
        '${Formatters.dateTime(item.createdAt)} • ${item.olehNama}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in item.rincian)
          Text(
            'Lot ${r.nomorLot} • kedaluwarsa ${Formatters.date(r.tanggal)} '
            '• ${r.jumlah} unit',
          ),
        if (item.alasan.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Alasan: ${item.alasan}'),
        ],
      ],
    );
  }
}