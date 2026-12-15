import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/pesanan.dart';
import '../../navigation/route_paths.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/pesanan_daftar_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/pesanan_filter.dart';
import '../../widgets/status_pesanan_chip.dart';

class PesananMasukScreen extends ConsumerStatefulWidget {
  const PesananMasukScreen({super.key});

  @override
  ConsumerState<PesananMasukScreen> createState() => _PesananMasukScreenState();
}

class _PesananMasukScreenState extends ConsumerState<PesananMasukScreen> {
  FilterPesanan _filter = FilterPesanan.perluTindakan;

  @override
  Widget build(BuildContext context) {
    final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
    final async = ref.watch(pesananApotekProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Masuk')),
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
          : Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      for (final f in FilterPesanan.values) ...[
                        ChoiceChip(
                          label: Text(f.label),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: async.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Gagal memuat pesanan.'),
                          TextButton(
                            onPressed: () => ref.invalidate(pesananApotekProvider),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                    data: (semua) {
                      final list =
                          semua.where((p) => _filter.cocok(p.status)).toList();
                      if (list.isEmpty) {
                        return const Center(child: Text('Tidak ada pesanan.'));
                      }
                      return ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final p = list[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Icon(
                                p.adaResep
                                    ? Icons.description_outlined
                                    : Icons.shopping_bag_outlined,
                              ),
                            ),
                            title: Text(
                              '${Formatters.nomorPesanan(p.id)} • ${p.penerima}',
                            ),
                            subtitle: Text(
                              '${p.items.length} jenis obat • '
                              '${Formatters.rupiah(p.total)}'
                              '${p.adaResep ? '\nButuh verifikasi resep' : ''}',
                            ),
                            isThreeLine: p.adaResep,
                            trailing: StatusPesananChip(status: p.status),
                            onTap: () => context
                                .go(RoutePaths.apotekerPesananDetail(p.id)),
                          );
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