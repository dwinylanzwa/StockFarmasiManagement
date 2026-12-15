import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/keranjang.dart';
import '../../models/ketersediaan.dart';
import '../../navigation/route_paths.dart';
import '../../providers/keranjang_provider.dart';
import '../../providers/ketersediaan_provider.dart';
import '../../utils/formatters.dart';

class KeranjangScreen extends ConsumerWidget {
  const KeranjangScreen({super.key});

  Future<void> _kosongkan(BuildContext context, WidgetRef ref) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua obat di keranjang akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (ya ?? false) ref.read(keranjangProvider.notifier).kosongkan();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keranjang = ref.watch(keranjangProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (!keranjang.kosong)
            IconButton(
              tooltip: 'Kosongkan keranjang',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _kosongkan(context, ref),
            ),
        ],
      ),
      body: keranjang.kosong
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 56,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    const Text('Keranjang masih kosong.'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(RoutePaths.penggunaObat),
                      child: const Text('Cari obat'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.local_pharmacy_outlined),
                          title: Text(keranjang.apotekNama),
                          subtitle: const Text(
                            'Semua obat di keranjang diambil dari apotek ini.',
                          ),
                        ),
                      ),
                      if (keranjang.adaWajibResep) ...[
                        const SizedBox(height: 8),
                        _ResepNote(scheme: theme.colorScheme),
                      ],
                      const SizedBox(height: 8),
                      for (final item in keranjang.items)
                        _CartLine(
                          item: item,
                          apotekId: keranjang.apotekId ?? '',
                        ),
                    ],
                  ),
                ),
                _BottomBar(
                  total: keranjang.subtotal,
                  adaResep: keranjang.adaWajibResep,
                ),
              ],
            ),
    );
  }
}

class _ResepNote extends StatelessWidget {
  const _ResepNote({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.description_outlined, color: scheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Ada obat yang wajib resep dokter. Anda akan diminta mengunggah '
              'foto resep sebelum checkout, dan apoteker akan memeriksanya.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLine extends ConsumerWidget {
  const _CartLine({required this.item, required this.apotekId});

  final KeranjangItem item;
  final String apotekId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifier = ref.read(keranjangProvider.notifier);
    final key = (apotekId: apotekId, obatId: item.obatId);
    final live = ref.watch(ketersediaanItemProvider(key));

    // Harga di apotek berubah: salinan di keranjang ikut diperbarui.
ref.listen<AsyncValue<Ketersediaan?>>(
  ketersediaanItemProvider(key),
  (_, next) {
    final harga = next.valueOrNull?.harga ?? 0;
    if (harga > 0 && harga != item.harga) {
      Future<void>.microtask(
        () => notifier.perbaruiHarga(item.obatId, harga),
      );
    }
  },
);

    // null = stok belum termuat.
    final tersedia =
        live.hasValue ? (live.value?.tersedia(DateTime.now()) ?? 0) : null;
    final batas = tersedia == null || tersedia > KeranjangLimits.maksPerItem
        ? KeranjangLimits.maksPerItem
        : tersedia;
    final habis = tersedia != null && tersedia == 0;
    final kurang = tersedia != null && tersedia > 0 && item.jumlah > tersedia;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nama, style: theme.textTheme.titleMedium),
                      Text('${Formatters.rupiah(item.harga)} / unit'),
                      if (item.wajibResep)
                        Text(
                          'Wajib resep',
                          style: theme.textTheme.labelMedium
                              ?.copyWith(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => notifier.hapus(item.obatId),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Kurangi',
                  icon: const Icon(Icons.remove),
                  onPressed: item.jumlah > 1
                      ? () => notifier.ubahJumlah(item.obatId, item.jumlah - 1)
                      : null,
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    '${item.jumlah}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Tambah',
                  icon: const Icon(Icons.add),
                  onPressed: item.jumlah < batas && !habis
                      ? () => notifier.ubahJumlah(item.obatId, item.jumlah + 1)
                      : null,
                ),
                const Spacer(),
                Text(
                  Formatters.rupiah(item.subtotal),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            if (habis)
              Text(
                'Stok habis. Hapus obat ini untuk melanjutkan.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (kurang)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Stok tersisa $tersedia.',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                  TextButton(
                    onPressed: () => notifier.ubahJumlah(item.obatId, tersedia),
                    child: const Text('Sesuaikan'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.total, required this.adaResep});

  final int total;
  final bool adaResep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      elevation: 8,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Total obat')),
                  Text(
                    Formatters.rupiah(total),
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
              Text(
                'Ongkos kirim dihitung saat checkout.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go(
                  adaResep
                      ? RoutePaths.penggunaResep
                      : RoutePaths.penggunaCheckout,
                ),
                child: Text(
                  adaResep ? 'Lanjut: Unggah Resep' : 'Lanjut ke Checkout',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}