import 'apotek.dart';
import 'ketersediaan.dart';

/// Apotek yang saat ini menyediakan suatu obat (untuk tampilan Pengguna).
class ApotekPenyedia {
  const ApotekPenyedia({
    required this.apotek,
    required this.tersedia,
    required this.sedangBuka,
    this.kedaluwarsaTerdekat,
  });

  final Apotek apotek;
  final int tersedia;
  final bool sedangBuka;
  final DateTime? kedaluwarsaTerdekat;

  /// Menggabungkan daftar apotek dan ketersediaan satu obat.
  ///
  /// Hanya apotek **aktif** dengan stok tersedia > 0 yang disertakan.
  /// Urutan: yang sedang buka lebih dulu, lalu nama.
  static List<ApotekPenyedia> gabungkan({
    required List<Apotek> apotek,
    required List<Ketersediaan> ketersediaan,
    required DateTime now,
  }) {
    final aktif = {
      for (final a in apotek)
        if (a.isActive) a.id: a,
    };

    final hasil = <ApotekPenyedia>[];
    for (final item in ketersediaan) {
      final a = aktif[item.apotekId];
      if (a == null) continue;
      final jumlah = item.tersedia(now);
      if (jumlah <= 0) continue;
      hasil.add(
        ApotekPenyedia(
          apotek: a,
          tersedia: jumlah,
          sedangBuka: a.jadwal.bukaPada(now),
          kedaluwarsaTerdekat: item.kedaluwarsaTerdekat(now),
        ),
      );
    }

    hasil.sort((a, b) {
      if (a.sedangBuka != b.sedangBuka) return a.sedangBuka ? -1 : 1;
      return a.apotek.nama.toLowerCase().compareTo(b.apotek.nama.toLowerCase());
    });
    return hasil;
  }
}