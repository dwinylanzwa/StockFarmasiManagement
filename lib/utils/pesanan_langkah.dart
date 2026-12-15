import '../models/pesanan.dart';

/// Urutan langkah status yang akan dilalui sebuah pesanan.
abstract final class PesananLangkah {
  static List<StatusPesanan> untuk(Pesanan p) => [
        if (p.metode.bayarDimuka) StatusPesanan.menungguPembayaran,
        if (p.adaResep) StatusPesanan.menungguVerifikasiResep,
        StatusPesanan.diproses,
        StatusPesanan.dikemas,
        StatusPesanan.dalamPengiriman,
        StatusPesanan.selesai,
      ];

  /// Indeks langkah saat ini; -1 jika dibatalkan atau tidak ada di daftar.
  static int indeks(Pesanan p) {
    if (p.status == StatusPesanan.dibatalkan) return -1;
    return untuk(p).indexOf(p.status);
  }
}