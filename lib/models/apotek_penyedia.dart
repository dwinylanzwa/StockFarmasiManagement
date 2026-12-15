import '../utils/geo.dart';
import 'apotek.dart';
import 'ketersediaan.dart';
import 'koordinat.dart';

/// Apotek yang saat ini menyediakan suatu obat (untuk tampilan Pengguna).
class ApotekPenyedia {
  const ApotekPenyedia({
    required this.apotek,
    required this.tersedia,
    required this.sedangBuka,
    this.kedaluwarsaTerdekat,
    this.jarakMeter,
    this.harga = 0,
  });

  final Apotek apotek;
  final int tersedia;
  final bool sedangBuka;
  final DateTime? kedaluwarsaTerdekat;
  

  /// Jarak garis lurus dari lokasi Pengguna; `null` jika lokasi belum ada.
  final double? jarakMeter;
  /// Harga jual per unit (rupiah). 0 berarti belum ditetapkan.
  final int harga;

  /// Menggabungkan daftar apotek dan ketersediaan satu obat.
  ///
  /// Hanya apotek **aktif** dengan stok tersedia > 0 yang disertakan.
  /// Urutan: yang sedang buka lebih dulu, lalu yang terdekat (jika
  /// [lokasi] diketahui), lalu nama.
  static List<ApotekPenyedia> gabungkan({
    required List<Apotek> apotek,
    required List<Ketersediaan> ketersediaan,
    required DateTime now,
    Koordinat? lokasi,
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
          harga: item.harga,
          jarakMeter: lokasi == null
              ? null
              : Geo.jarakMeter(lokasi, Koordinat(a.latitude, a.longitude)),
        ),
      );
    }

    hasil.sort((a, b) {
      if (a.sedangBuka != b.sedangBuka) return a.sedangBuka ? -1 : 1;
      final ja = a.jarakMeter;
      final jb = b.jarakMeter;
      if (ja != null && jb != null) {
        final byJarak = ja.compareTo(jb);
        if (byJarak != 0) return byJarak;
      }
      return a.apotek.nama.toLowerCase().compareTo(b.apotek.nama.toLowerCase());
    });
    return hasil;
  }
}