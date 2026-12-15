import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../errors/admin_exception.dart';
import '../../models/batch.dart';
import '../../models/stok_obat.dart';
import '../../providers/obat_provider.dart';
import '../../providers/stok_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/harga_dialog.dart';
import '../../widgets/stok_dialogs.dart';

class StokDetailScreen extends ConsumerWidget {
  const StokDetailScreen({required this.obatId, super.key});

  final String obatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final obat = ref.watch(obatByIdProvider(obatId)).valueOrNull;
    final stokAsync = ref.watch(myStokObatProvider(obatId));

    return Scaffold(
      appBar: AppBar(title: Text(obat?.displayName ?? 'Stok Obat')),
      body: stokAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Gagal memuat stok.')),
        data: (stok) => _Body(
          obatId: obatId,
          stok: stok,
          wajibAlasanKeluar: obat?.golongan.isControlled ?? false,
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.obatId,
    required this.stok,
    required this.wajibAlasanKeluar,
  });

  final String obatId;
  final StokObat stok;
  final bool wajibAlasanKeluar;

   Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Batch batch,
  ) async {
    final alasan = await showDeleteBatchDialog(context, batch);
    if (alasan == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(stokControllerProvider).hapusBatch(
            obatId: obatId,
            batchId: batch.id,
            alasan: alasan,
          );
      messenger.showSnackBar(const SnackBar(content: Text('Batch dihapus.')));
    } on AdminActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final tersedia = stok.tersedia(now);
    final batches = stok.fefoBatches;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stok tersedia', style: theme.textTheme.labelMedium),
                Text('$tersedia', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Total fisik ${stok.totalFisik} '
                  '(termasuk batch kedaluwarsa)',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _HargaCard(obatId: obatId, harga: stok.harga),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => showBatchFormDialog(context, obatId),
                icon: const Icon(Icons.add),
                label: const Text('Tambah batch'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: tersedia == 0
                    ? null
                    : () => showIssueStockDialog(
                          context,
                          obatId: obatId,
                          tersedia: tersedia,
                          wajibAlasan: wajibAlasanKeluar,
                        ),
                icon: const Icon(Icons.outbox_outlined),
                label: const Text('Keluarkan'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Batch (urut FEFO)', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (batches.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Belum ada batch. Tambahkan lewat barang masuk.'),
          )
        else
          for (final batch in batches)
            _BatchTile(
              batch: batch,
              status: batch.statusAt(now),
              onDelete: () => _confirmDelete(context, ref, batch),
            ),
      ],
    );
  }
}

class _BatchTile extends StatelessWidget {
  const _BatchTile({
    required this.batch,
    required this.status,
    required this.onDelete,
  });

  final Batch batch;
  final BatchStatus status;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      BatchStatus.expired => ('Kedaluwarsa', scheme.error),
      BatchStatus.segera => ('Segera kedaluwarsa', scheme.tertiary),
      BatchStatus.aman => ('Aman', scheme.primary),
    };

    return Card(
      child: ListTile(
        leading: Icon(
          status == BatchStatus.aman
              ? Icons.inventory_2_outlined
              : Icons.warning_amber_rounded,
          color: color,
        ),
        title: Text('Lot ${batch.nomorLot} • ${batch.jumlah} unit'),
        subtitle: Text(
          'Kedaluwarsa ${Formatters.date(batch.tanggal)}\n$label',
          style: TextStyle(color: color),
        ),
        isThreeLine: true,
        trailing: IconButton(
          tooltip: 'Hapus batch',
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
      ),
    );
  }
}

class _HargaCard extends StatelessWidget {
  const _HargaCard({required this.obatId, required this.harga});

  final String obatId;
  final int harga;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.sell_outlined),
        title: const Text('Harga jual'),
        subtitle: Text(
          harga > 0
              ? Formatters.rupiah(harga)
              : 'Belum ditetapkan. Obat belum bisa dibeli Pengguna.',
        ),
        trailing: TextButton(
          onPressed: () => showHargaDialog(
            context,
            obatId: obatId,
            hargaSaatIni: harga,
          ),
          child: Text(harga > 0 ? 'Ubah' : 'Atur'),
        ),
      ),
    );
  }
}