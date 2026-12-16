import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/pesanan_exception.dart';
import '../../models/pesanan.dart';
import '../../navigation/route_paths.dart';
import '../../providers/pesanan_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/alasan_dialog.dart';
import '../../widgets/pesanan_timeline.dart';
import '../../widgets/status_pesanan_chip.dart';

class PesananTrackingScreen extends ConsumerStatefulWidget {
  const PesananTrackingScreen({required this.pesananId, super.key});

  final String pesananId;

  @override
  ConsumerState<PesananTrackingScreen> createState() =>
      _PesananTrackingScreenState();
}

class _PesananTrackingScreenState extends ConsumerState<PesananTrackingScreen> {
  bool _sibuk = false;

  static const _bisaDibatalkan = {
    StatusPesanan.menungguPembayaran,
    StatusPesanan.menungguVerifikasiResep,
    StatusPesanan.diproses,
  };

  Future<void> _batalkan() async {
    final alasan = await tampilkanAlasanDialog(
      context,
      judul: 'Batalkan pesanan?',
      petunjuk: 'Pesanan tidak dapat dibatalkan setelah dikemas. Tulis alasan '
          'pembatalan.',
      tombol: 'Batalkan pesanan',
    );
    if (alasan == null || !mounted || _sibuk) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sibuk = true);
    try {
      await ref
          .read(pesananControllerProvider)
          .batalkan(widget.pesananId, alasan);
      messenger.showSnackBar(const SnackBar(content: Text('Pesanan dibatalkan.')));
    } on PesananException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on FirebaseException catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal membatalkan. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  static String _penjelasan(Pesanan p) {
    return switch (p.status) {
      StatusPesanan.menungguPembayaran => 'Selesaikan pembayaran agar pesanan diteruskan ke apotek.',
      StatusPesanan.menungguVerifikasiResep => 'Apoteker sedang memeriksa resep Anda.',
      StatusPesanan.diproses => 'Pesanan diterima apotek dan sedang disiapkan.',
      StatusPesanan.dikemas => 'Obat sedang dikemas.',
      StatusPesanan.dalamPengiriman => 'Pesanan dalam perjalanan ke alamat Anda.',
      StatusPesanan.selesai => 'Pesanan selesai. Terima kasih.',
      StatusPesanan.dibatalkan => 'Pesanan dibatalkan.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(pesananDetailProvider(widget.pesananId));

    return Scaffold(
      appBar: AppBar(title: const Text('Lacak Pesanan')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Pesanan tidak bisa dimuat.')),
        data: (p) {
          if (p == null) return const Center(child: Text('Pesanan tidak ditemukan.'));
          final menungguBayar = p.status == StatusPesanan.menungguPembayaran;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              Formatters.nomorPesanan(p.id),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          StatusPesananChip(status: p.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(_penjelasan(p)),
                      if (p.status == StatusPesanan.dibatalkan &&
                          p.alasanBatal.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          p.statusResep == StatusResep.ditolak
                              ? 'Resep ditolak apoteker: ${p.alasanBatal}'
                              : 'Alasan: ${p.alasanBatal}',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PesananTimeline(pesanan: p),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.apotekNama, style: theme.textTheme.titleSmall),
                      const Divider(height: 20),
                      for (final item in p.items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(child: Text('${item.jumlah} × ${item.nama}')),
                              Text(Formatters.rupiah(item.subtotal)),
                            ],
                          ),
                        ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          const Expanded(child: Text('Ongkos kirim')),
                          Text(p.ongkir == 0 ? 'Gratis' : Formatters.rupiah(p.ongkir)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(child: Text('Total', style: theme.textTheme.titleMedium)),
                          Text(Formatters.rupiah(p.total), style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p.metode.label} • ${p.sudahBayar ? 'sudah dibayar' : 'belum dibayar'}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (p.adaResep)
                        Text(
                          'Resep: ${p.statusResep.name}'
                          '${p.resepAi == null ? '' : ' • AI: ${p.resepAi!.label}'}',
                          style: theme.textTheme.bodySmall,
                        ),
                      const Divider(height: 20),
                      Text('${p.penerima} • ${p.telepon}'),
                      Text(p.alamat),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (menungguBayar)
                FilledButton(
                  onPressed: () => context.go(RoutePaths.pembayaranDi(p.id)),
                  child: const Text('Bayar sekarang'),
                ),
              if (_bisaDibatalkan.contains(p.status)) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _sibuk ? null : _batalkan,
                  child: const Text('Batalkan pesanan'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}