import '../models/pesanan.dart';

/// Penyaring daftar pesanan di layar Apoteker.
enum FilterPesanan {
  perluTindakan('Perlu tindakan'),
  menungguBayar('Menunggu bayar'),
  berjalan('Dikemas / dikirim'),
  selesai('Selesai'),
  dibatalkan('Dibatalkan'),
  semua('Semua');

  const FilterPesanan(this.label);

  final String label;

  bool cocok(StatusPesanan s) => switch (this) {
        FilterPesanan.perluTindakan => s == StatusPesanan.menungguVerifikasiResep ||
            s == StatusPesanan.diproses,
        FilterPesanan.menungguBayar => s == StatusPesanan.menungguPembayaran,
        FilterPesanan.berjalan =>
          s == StatusPesanan.dikemas || s == StatusPesanan.dalamPengiriman,
        FilterPesanan.selesai => s == StatusPesanan.selesai,
        FilterPesanan.dibatalkan => s == StatusPesanan.dibatalkan,
        FilterPesanan.semua => true,
      };
}