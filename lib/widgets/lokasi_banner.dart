import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lokasi_state.dart';
import '../providers/lokasi_provider.dart';

/// Kartu untuk meminta lokasi Pengguna dan menampilkan statusnya.
class LokasiBanner extends ConsumerWidget {
  const LokasiBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lokasiPenggunaProvider);
    final notifier = ref.read(lokasiPenggunaProvider.notifier);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: switch (state) {
          LokasiBelumDiminta() => _Prompt(
              pesan: 'Urutkan apotek dari yang terdekat. Lokasi hanya dipakai '
                  'di perangkat ini dan tidak disimpan.',
              aksi: FilledButton.tonalIcon(
                onPressed: notifier.perbarui,
                icon: const Icon(Icons.my_location),
                label: const Text('Gunakan lokasi saya'),
              ),
            ),
          LokasiMemuat() => const Row(
              children: [
                SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Mencari lokasi Anda…')),
              ],
            ),
          LokasiTersedia() => Row(
              children: [
                const Icon(Icons.near_me, size: 20),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Diurutkan dari lokasi Anda: yang sedang buka dulu, lalu '
                    'terdekat.',
                  ),
                ),
                IconButton(
                  tooltip: 'Perbarui lokasi',
                  icon: const Icon(Icons.refresh),
                  onPressed: notifier.perbarui,
                ),
              ],
            ),
          LokasiBermasalah(:final masalah) => _buildMasalah(masalah, notifier),
        },
      ),
    );
  }

  Widget _buildMasalah(
    LokasiMasalah masalah,
    LokasiPenggunaNotifier notifier,
  ) {
    final (pesan, labelPengaturan, bukaPengaturan) = switch (masalah) {
      LokasiMasalah.layananMati => (
          'Layanan lokasi di perangkat mati. Aktifkan lalu coba lagi.',
          'Buka pengaturan lokasi',
          notifier.bukaPengaturanLokasi,
        ),
      LokasiMasalah.ditolak => (
          'Izin lokasi ditolak. Apotek tetap bisa dilihat tanpa urutan jarak.',
          null,
          null,
        ),
      LokasiMasalah.ditolakPermanen => (
          'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi '
              'untuk mengurutkan berdasarkan jarak.',
          'Buka pengaturan aplikasi',
          notifier.bukaPengaturanAplikasi,
        ),
      LokasiMasalah.gagal => (
          'Lokasi belum berhasil didapat. Pastikan sinyal atau GPS baik, lalu '
              'coba lagi.',
          null,
          null,
        ),
    };

    return _Prompt(
      pesan: pesan,
      aksi: Wrap(
        spacing: 8,
        children: [
          if (bukaPengaturan != null && labelPengaturan != null)
            FilledButton.tonal(
              onPressed: bukaPengaturan,
              child: Text(labelPengaturan),
            ),
          TextButton(
            onPressed: notifier.perbarui,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.pesan, required this.aksi});

  final String pesan;
  final Widget aksi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(pesan),
        const SizedBox(height: 8),
        aksi,
      ],
    );
  }
}