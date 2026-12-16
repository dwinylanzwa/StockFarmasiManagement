import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/pesanan_exception.dart';
import '../../models/pesanan.dart';
import '../../navigation/route_paths.dart';
import '../../providers/pesanan_provider.dart';
import '../../utils/formatters.dart';

class PembayaranScreen extends ConsumerStatefulWidget {
  const PembayaranScreen({super.key, required this.pesananId});

  final String pesananId;

  @override
  ConsumerState<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends ConsumerState<PembayaranScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _bayar() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(pesananControllerProvider).bayar(widget.pesananId);
      messenger.showSnackBar(
        const SnackBar(content: Text('Pembayaran berhasil (simulasi).')),
      );
    } on PesananException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => _error = 'Gagal memproses pembayaran (${e.code}).');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(pesananDetailProvider(widget.pesananId));

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Anda')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Pesanan tidak bisa dimuat. Periksa koneksi Anda.'),
          ),
        ),
        data: (pesanan) {
          if (pesanan == null) {
            return const Center(child: Text('Pesanan tidak ditemukan.'));
          }
          return _Isi(
            pesanan: pesanan,
            saving: _saving,
            error: _error,
            onBayar: _bayar,
          );
        },
      ),
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({
    required this.pesanan,
    required this.saving,
    required this.error,
    required this.onBayar,
  });

  final Pesanan pesanan;
  final bool saving;
  final String? error;
  final VoidCallback onBayar;

  static String _nomorVa(String id) {
    final angka = id.codeUnits.fold<int>(7, (h, c) => (h * 131 + c) % 10000000000);
    return '8808${angka.toString().padLeft(10, '0')}';
  }

  String get _penjelasan {
    return switch (pesanan.status) {
      StatusPesanan.menungguPembayaran =>
        'Selesaikan pembayaran agar pesanan diteruskan ke apotek.',
      StatusPesanan.menungguVerifikasiResep =>
        'Resep Anda sedang diperiksa apoteker. Anda akan melihat statusnya '
            'berubah setelah apoteker memutuskan.',
      StatusPesanan.diproses => 'Pesanan diterima apotek dan sedang diproses.',
      StatusPesanan.dikemas => 'Pesanan sedang dikemas.',
      StatusPesanan.dalamPengiriman => 'Pesanan dalam pengiriman.',
      StatusPesanan.selesai => 'Pesanan selesai.',
      StatusPesanan.dibatalkan => pesanan.alasanBatal.isEmpty
          ? 'Pesanan dibatalkan.'
          : 'Pesanan dibatalkan: ${pesanan.alasanBatal}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final menunggu = pesanan.status == StatusPesanan.menungguPembayaran;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status', style: theme.textTheme.labelMedium),
                Text(pesanan.status.label, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(_penjelasan),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (menunggu) _Instruksi(pesanan: pesanan, nomorVa: _nomorVa(pesanan.id)),
        if (!menunggu &&
            pesanan.metode == MetodeBayar.cod &&
            pesanan.status != StatusPesanan.dibatalkan)
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Bayar saat obat diterima'),
              subtitle: Text(
                'Siapkan uang tunai ${Formatters.rupiah(pesanan.total)}.',
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pesanan.apotekNama, style: theme.textTheme.titleSmall),
                const Divider(height: 20),
                for (final item in pesanan.items)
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
                    Text(
                      pesanan.ongkir == 0
                          ? 'Gratis'
                          : Formatters.rupiah(pesanan.ongkir),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      Formatters.rupiah(pesanan.total),
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const Divider(height: 20),
                Text('${pesanan.penerima} • ${pesanan.telepon}'),
                Text(pesanan.alamat),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        if (menunggu)
          FilledButton(
            onPressed: saving ? null : onBayar,
            child: saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Saya sudah bayar (simulasi)'),
          ),
        OutlinedButton(
          onPressed: () => context.go(RoutePaths.penggunaPesananDetail(pesanan.id)),
          child: const Text('Lacak pesanan'),
        ),
        if (!menunggu)
          TextButton(
            onPressed: () => context.go(RoutePaths.penggunaObat),
            child: const Text('Kembali ke daftar obat'),
          ),
      ],
    );
  }
}

class _Instruksi extends StatelessWidget {
  const _Instruksi({required this.pesanan, required this.nomorVa});

  final Pesanan pesanan;
  final String nomorVa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (judul, isi) = switch (pesanan.metode) {
      MetodeBayar.transferBank => (
          'Transfer ke virtual account',
          nomorVa,
        ),
      MetodeBayar.eWallet => (
          'Bayar lewat e-wallet',
          'Buka e-wallet Anda dan konfirmasi pembayaran.',
        ),
      MetodeBayar.qris => (
          'Pindai QRIS',
          'Pindai kode di bawah dengan aplikasi pembayaran Anda.',
        ),
      MetodeBayar.cod => ('', ''),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (pesanan.metode == MetodeBayar.qris)
              Center(
                child: Icon(
                  Icons.qr_code_2,
                  size: 160,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            SelectableText(
              isi,
              style: pesanan.metode == MetodeBayar.transferBank
                  ? theme.textTheme.titleLarge
                  : theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Jumlah: ${Formatters.rupiah(pesanan.total)}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Ini simulasi prototype. Tidak ada uang yang dipindahkan; tekan '
              'tombol di bawah untuk menandai pesanan sebagai dibayar.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}