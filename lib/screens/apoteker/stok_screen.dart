import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/admin_exception.dart';
import '../../navigation/route_paths.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/obat_provider.dart';
import '../../providers/stok_provider.dart';
import '../../widgets/obat_browser.dart';
import '../../widgets/stok_chip.dart';

class StokScreen extends ConsumerWidget {
  const StokScreen({super.key});

  Future<void> _sinkronkan(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final total =
          await ref.read(stokControllerProvider).sinkronkanKetersediaan();
      messenger.showSnackBar(
        SnackBar(content: Text('$total obat disinkronkan.')),
      );
    } on AdminActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stok'),
        actions: [
          IconButton(
            tooltip: 'Riwayat transaksi',
            icon: const Icon(Icons.history),
            onPressed: () => context.go(RoutePaths.apotekerStokRiwayat),
          ),
          IconButton(
            tooltip: 'Sinkronkan ketersediaan untuk Pengguna',
            icon: const Icon(Icons.sync),
            onPressed:
                apotekId == null ? null : () => _sinkronkan(context, ref),
          ),
        ],
      ),
      body: apotekId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Anda belum ditugaskan ke apotek. Hubungi Superadmin.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : const _StokList(),
    );
  }
}

class _StokList extends ConsumerWidget {
  const _StokList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Hanya obat aktif yang bisa diberi stok.
    final obatAsync = ref
        .watch(allObatStreamProvider)
        .whenData((list) => list.where((o) => o.isActive).toList());
    final stokAsync = ref.watch(myStokProvider);

    if (stokAsync.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat data stok.'),
            TextButton(
              onPressed: () => ref.invalidate(myStokProvider),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    return ObatBrowser(
      obatAsync: obatAsync,
      onRetry: () => ref.invalidate(allObatStreamProvider),
      onTapObat: (obat) => context.go(RoutePaths.apotekerStokDetail(obat.id)),
      trailingBuilder: (obat) =>
          StokChip(stok: stokAsync.valueOrNull?[obat.id]),
    );
  }
}