import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../navigation/route_paths.dart';
import '../providers/pesanan_daftar_provider.dart';

/// Pintasan ke "Pesanan Masuk" di dashboard Apoteker.
class PesananMasukCard extends ConsumerWidget {
  const PesananMasukCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perlu = ref.watch(jumlahPerluTindakanProvider);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ListTile(
        leading: Badge(
          isLabelVisible: perlu > 0,
          label: Text('$perlu'),
          child: const Icon(Icons.inbox_outlined),
        ),
        title: const Text('Pesanan Masuk'),
        subtitle: Text(
          perlu > 0
              ? '$perlu pesanan perlu tindakan'
              : 'Periksa resep dan perbarui status pesanan',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(RoutePaths.apotekerPesanan),
      ),
    );
  }
}