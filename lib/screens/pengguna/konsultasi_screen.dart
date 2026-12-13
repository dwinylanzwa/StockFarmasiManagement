import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/konsultasi_provider.dart';
import '../../widgets/konsultasi_list.dart';

class PenggunaKonsultasiScreen extends ConsumerWidget {
  const PenggunaKonsultasiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(RoutePaths.penggunaKonsultasiBaru),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('Konsultasi Baru'),
      ),
      body: KonsultasiList(
        async: ref.watch(myKonsultasiStreamProvider),
        onRetry: () => ref.invalidate(myKonsultasiStreamProvider),
        onTap: (item) =>
            context.go(RoutePaths.penggunaKonsultasiDetail(item.id)),
        emptyText:
            'Belum ada konsultasi. Tekan "Konsultasi Baru" untuk bertanya '
            'kepada apoteker.',
        bottomInset: 96,
      ),
    );
  }
}