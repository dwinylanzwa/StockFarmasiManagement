import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../errors/pesanan_exception.dart';
import '../../models/pesanan.dart';
import '../../providers/ketersediaan_provider.dart';
import '../../providers/pesanan_daftar_provider.dart';
import '../../providers/pesanan_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/alasan_dialog.dart';
import '../../widgets/status_pesanan_chip.dart';

class PesananApotekerDetailScreen extends ConsumerStatefulWidget {
  const PesananApotekerDetailScreen({required this.pesananId, super.key});

  final String pesananId;

  @override
  ConsumerState<PesananApotekerDetailScreen> createState() =>
      _PesananApotekerDetailScreenState();
}

class _PesananApotekerDetailScreenState
    extends ConsumerState<PesananApotekerDetailScreen> {
  bool _sibuk = false;

  PesananApotekerController get _aksi =>
      ref.read(pesananApotekerControllerProvider);

  Future<void> _jalankan(Future<void> Function() aksi, String sukses) async {
    if (_sibuk) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sibuk = true);
    try {
      await aksi();
      messenger.showSnackBar(SnackBar(content: Text(sukses)));
    } on PesananException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Terjadi kesalahan. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<bool> _konfirmasi(String judul, String isi, String tombol) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(tombol),
          ),
        ],
      ),
    );
    return ya ?? false;
  }

  Future<void> _tolak(
    Pesanan p, {
    required String judul,
    required Future<void> Function(String alasan) aksi,
    required String sukses,
  }) async {
    final alasan = await tampilkanAlasanDialog(
      context,
      judul: judul,
      petunjuk: 'Alasan akan terlihat oleh Pengguna.',
      tombol: 'Kirim',
    );
    if (alasan == null || !mounted) return;
    await _jalankan(() => aksi(alasan), sukses);
  }

  Future<void> _lihatResep(Pesanan p) {
    return showDialog<void>(
      context: context,
      builder: (_) => _ResepDialog(pesanan: p),
    );
  }

  List<Widget> _tombol(Pesanan p, {required bool stokKurang}) {
    switch (p.status) {
      case StatusPesanan.menungguPembayaran:
        return [
          const Text('Menunggu pembayaran Pengguna.'),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _sibuk
                ? null
                : () => _tolak(
                      p,
                      judul: 'Batalkan pesanan?',
                      aksi: (a) => _aksi.tolakPesanan(p, a),
                      sukses: 'Pesanan dibatalkan.',
                    ),
            child: const Text('Batalkan pesanan'),
          ),
        ];
      case StatusPesanan.menungguVerifikasiResep:
        return [
          FilledButton(
            onPressed: _sibuk
                ? null
                : () async {
                    final ya = await _konfirmasi(
                      'Setujui resep?',
                      'Pesanan akan masuk ke status Diproses.',
                      'Setujui',
                    );
                    if (ya && mounted) {
                      await _jalankan(() => _aksi.setujuiResep(p), 'Resep disetujui.');
                    }
                  },
            child: const Text('Setujui resep'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _sibuk
                ? null
                : () => _tolak(
                      p,
                      judul: 'Tolak resep',
                      aksi: (a) => _aksi.tolakResep(p, a),
                      sukses: 'Resep ditolak, pesanan dibatalkan.',
                    ),
            child: const Text('Tolak resep'),
          ),
        ];
      case StatusPesanan.diproses:
        return [
          if (stokKurang)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Stok tidak mencukupi. Tolak pesanan atau tambah stok dulu.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _sibuk || stokKurang
                ? null
                : () async {
                    final ya = await _konfirmasi(
                      'Kemas pesanan?',
                      'Stok akan dikurangi otomatis dengan aturan FEFO dan '
                          'dicatat di riwayat stok. Tindakan ini tidak dapat '
                          'dibatalkan.',
                      'Kemas',
                    );
                    if (ya && mounted) {
                      await _jalankan(
                        () => _aksi.kemas(p),
                        'Pesanan dikemas dan stok dikurangi.',
                      );
                    }
                  },
            child: const Text('Kemas pesanan'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _sibuk
                ? null
                : () => _tolak(
                      p,
                      judul: 'Tolak pesanan',
                      aksi: (a) => _aksi.tolakPesanan(p, a),
                      sukses: 'Pesanan ditolak.',
                    ),
            child: const Text('Tolak pesanan'),
          ),
        ];
      case StatusPesanan.dikemas:
        return [
          FilledButton(
            onPressed: _sibuk
                ? null
                : () => _jalankan(() => _aksi.kirim(p), 'Status: Dalam Pengiriman.'),
            child: const Text('Tandai dalam pengiriman'),
          ),
        ];
      case StatusPesanan.dalamPengiriman:
        return [
          FilledButton(
            onPressed: _sibuk
                ? null
                : () => _jalankan(() => _aksi.selesaikan(p), 'Pesanan selesai.'),
            child: Text(
              p.metode == MetodeBayar.cod
                  ? 'Tandai selesai (COD diterima)'
                  : 'Tandai selesai',
            ),
          ),
        ];
      case StatusPesanan.selesai:
      case StatusPesanan.dibatalkan:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(pesananDetailProvider(widget.pesananId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Pesanan tidak tersedia untuk apotek Anda.'),
          ),
        ),
        data: (p) {
          if (p == null) return const Center(child: Text('Pesanan tidak ditemukan.'));

          final now = DateTime.now();
          final cekStok = p.status == StatusPesanan.menungguPembayaran ||
              p.status == StatusPesanan.menungguVerifikasiResep ||
              p.status == StatusPesanan.diproses;
          var stokKurang = false;
          if (cekStok) {
            for (final i in p.items) {
              final k = ref.watch(
                ketersediaanItemProvider((apotekId: p.apotekId, obatId: i.obatId)),
              );
              if (k.hasValue && (k.value?.tersedia(now) ?? 0) < i.jumlah) {
                stokKurang = true;
              }
            }
          }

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
                      if (p.dibuat != null)
                        Text(
                          Formatters.dateTime(p.dibuat!),
                          style: theme.textTheme.bodySmall,
                        ),
                      const Divider(height: 20),
                      Text('${p.penerima} • ${p.telepon}'),
                      Text(p.alamat),
                      if (p.catatan.isNotEmpty) Text('Catatan: ${p.catatan}'),
                      const SizedBox(height: 8),
                      Text(
                        '${p.metode.label} • '
                        '${p.sudahBayar ? 'sudah dibayar' : 'belum dibayar'}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (p.status == StatusPesanan.dibatalkan &&
                          p.alasanBatal.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Alasan: ${p.alasanBatal}',
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Obat dipesan', style: theme.textTheme.titleSmall),
                      const Divider(height: 20),
                      for (final item in p.items)
                        _BarisItem(pesanan: p, item: item, cekStok: cekStok),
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
                          Expanded(
                            child: Text('Total', style: theme.textTheme.titleMedium),
                          ),
                          Text(
                            Formatters.rupiah(p.total),
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (p.adaResep) ...[
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Resep dokter', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Text(
                          'Pemeriksaan awal AI (simulasi): '
                          '${p.resepAi?.label ?? '-'}',
                        ),
                        Text(
                          'Status resep: ${p.statusResep.name}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'AI hanya membantu pemeriksaan awal. Keputusan '
                          'menyetujui atau menolak ada pada Anda.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => _lihatResep(p),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Lihat foto resep'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ..._tombol(p, stokKurang: stokKurang),
            ],
          );
        },
      ),
    );
  }
}

class _BarisItem extends ConsumerWidget {
  const _BarisItem({
    required this.pesanan,
    required this.item,
    required this.cekStok,
  });

  final Pesanan pesanan;
  final PesananItem item;
  final bool cekStok;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    String? infoStok;
    var kurang = false;

    if (cekStok) {
      final k = ref.watch(
        ketersediaanItemProvider(
          (apotekId: pesanan.apotekId, obatId: item.obatId),
        ),
      );
      if (k.hasValue) {
        final ada = k.value?.tersedia(DateTime.now()) ?? 0;
        kurang = ada < item.jumlah;
        infoStok = 'Stok tersedia: $ada';
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${item.jumlah} × ${item.nama}')),
              Text(Formatters.rupiah(item.subtotal)),
            ],
          ),
          if (item.wajibResep)
            Text('Wajib resep', style: TextStyle(color: scheme.error, fontSize: 12)),
          if (infoStok != null)
            Text(
              kurang ? '$infoStok (kurang dari jumlah dipesan)' : infoStok,
              style: TextStyle(
                color: kurang ? scheme.error : scheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

class _ResepDialog extends ConsumerWidget {
  const _ResepDialog({required this.pesanan});

  final Pesanan pesanan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(fotoResepProvider(pesanan.id));

    return AlertDialog(
      title: const Text('Foto resep'),
      content: SizedBox(
        width: double.maxFinite,
        child: async.when(
          loading: () => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const Text('Foto resep tidak bisa dimuat.'),
          data: (resep) {
            if (resep == null) return const Text('Pesanan ini tidak punya foto resep.');
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: InteractiveViewer(
                    child: Image.memory(resep.foto, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'AI (simulasi): ${resep.ai?.label ?? '-'}\n${resep.catatan}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}