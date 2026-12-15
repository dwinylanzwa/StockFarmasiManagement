import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/pesanan_daftar_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_pesanan_chip.dart';

class PesananSayaScreen extends ConsumerWidget {
  const PesananSayaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myPesananProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Saya')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Gagal memuat pesanan.'),
              TextButton(
                onPressed: () => ref.invalidate(myPesananProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Belum ada pesanan.', textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final p = list[index];
              final ringkas = p.items.length == 1
                  ? p.items.first.nama
                  : '${p.items.first.nama} +${p.items.length - 1} lainnya';
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
                title: Text('${Formatters.nomorPesanan(p.id)} • ${p.apotekNama}'),
                subtitle: Text(
                  '$ringkas\n${Formatters.rupiah(p.total)}'
                  '${p.dibuat == null ? '' : ' • ${Formatters.dateTime(p.dibuat!)}'}',
                ),
                isThreeLine: true,
                trailing: StatusPesananChip(status: p.status),
                onTap: () => context.go(RoutePaths.penggunaPesananDetail(p.id)),
              );
            },
          );
        },
      ),
    );
  }
}