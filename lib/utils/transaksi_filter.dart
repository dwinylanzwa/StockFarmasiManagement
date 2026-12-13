import '../models/transaksi_stok.dart';

/// Penyaringan riwayat transaksi di sisi klien.
abstract final class TransaksiFilter {
  /// [query] mencocokkan nama obat, nama petugas, alasan, atau nomor lot
  /// (tidak peka huruf besar/kecil). [tipe] `null` = semua jenis.
  /// [hanyaDiawasi] hanya menyertakan narkotika dan psikotropika.
  static List<TransaksiStok> apply(
    List<TransaksiStok> list, {
    String query = '',
    TransaksiTipe? tipe,
    bool hanyaDiawasi = false,
  }) {
    final q = query.trim().toLowerCase();
    return list.where((t) {
      if (tipe != null && t.tipe != tipe) return false;
      if (hanyaDiawasi && !t.golongan.isControlled) return false;
      if (q.isEmpty) return true;
      return t.obatNama.toLowerCase().contains(q) ||
          t.olehNama.toLowerCase().contains(q) ||
          t.alasan.toLowerCase().contains(q) ||
          t.rincian.any((r) => r.nomorLot.toLowerCase().contains(q));
    }).toList();
  }
}