import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/pesanan.dart';
import '../navigation/route_paths.dart';
import '../providers/pesanan_daftar_provider.dart';

/// Pintasan ke "Pesanan Saya" di dashboard Pengguna.
class PesananSayaCard extends ConsumerWidget {
  const PesananSayaCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aktif = (ref.watch(myPesananProvider).valueOrNull ?? const [])
        .where(
          (p) =>
              p.status != StatusPesanan.selesai &&
              p.status != StatusPesanan.dibatalkan,
        )
        .length;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: ListTile(
        leading: Badge(
          isLabelVisible: aktif > 0,
          label: Text('$aktif'),
          child: const Icon(Icons.receipt_long_outlined),
        ),
        title: const Text('Pesanan Saya'),
        subtitle: Text(
          aktif > 0 ? '$aktif pesanan sedang berjalan' : 'Lacak dan lihat riwayat pesanan',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(RoutePaths.penggunaPesanan),
      ),
    );
  }
}