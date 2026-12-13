import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/konsultasi_provider.dart';
import '../../widgets/konsultasi_list.dart';

class ApotekerKonsultasiScreen extends ConsumerWidget {
  const ApotekerKonsultasiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antrean = ref.watch(antreanKonsultasiStreamProvider);
    final ditangani = ref.watch(ditanganiKonsultasiStreamProvider);
    final jumlahAntrean = antrean.valueOrNull?.length ?? 0;

    void open(String id) =>
        context.go(RoutePaths.apotekerKonsultasiDetail(id));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Konsultasi'),
          bottom: TabBar(
            tabs: [
              Tab(text: jumlahAntrean > 0 ? 'Antrean ($jumlahAntrean)' : 'Antrean'),
              const Tab(text: 'Saya tangani'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            KonsultasiList(
              async: antrean,
              onRetry: () => ref.invalidate(antreanKonsultasiStreamProvider),
              onTap: (item) => open(item.id),
              emptyText: 'Tidak ada konsultasi yang menunggu.',
              showPengguna: true,
            ),
            KonsultasiList(
              async: ditangani,
              onRetry: () => ref.invalidate(ditanganiKonsultasiStreamProvider),
              onTap: (item) => open(item.id),
              emptyText: 'Anda belum menangani konsultasi apa pun.',
              showPengguna: true,
            ),
          ],
        ),
      ),
    );
  }
}