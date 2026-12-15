import 'package:equatable/equatable.dart';

import '../models/stok_obat.dart';

/// Satu notifikasi terjadwal. [waktu] adalah jam dinding WIB.
class RencanaNotifikasi extends Equatable {
  const RencanaNotifikasi({
    required this.id,
    required this.waktu,
    required this.judul,
    required this.isi,
    required this.rute,
  });

  final int id;
  final DateTime waktu;
  final String judul;
  final String isi;
  final String rute;

  @override
  List<Object?> get props => [id, waktu, judul, isi, rute];
}

/// Merancang pengingat kedaluwarsa dari stok: H-30 dan hari-H pukul 07.00,
/// digabung per tanggal kedaluwarsa.
abstract final class StokJadwal {
  static const int jam = 7;
  static const int hariSebelum = 30;
  static const int maks = 60;

  static List<RencanaNotifikasi> rencana(
    Map<String, StokObat> stok,
    DateTime now,
  ) {
    final perTanggal = <int, int>{};
    for (final s in stok.values) {
      for (final b in s.batches) {
        if (b.jumlah <= 0) continue;
        perTanggal.update(b.kedaluwarsa, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    final hasil = <RencanaNotifikasi>[];
    for (final entry in perTanggal.entries) {
      final exp = entry.key;
      final jumlah = entry.value;
      final tgl = DateTime(exp ~/ 10000, (exp ~/ 100) % 100, exp % 100);

      final segera =
          DateTime(tgl.year, tgl.month, tgl.day - hariSebelum, jam);
      if (segera.isAfter(now)) {
        hasil.add(
          RencanaNotifikasi(
            id: exp * 10 + 1,
            waktu: segera,
            judul: 'Batch segera kedaluwarsa',
            isi: '$jumlah batch obat akan kedaluwarsa $hariSebelum hari lagi.',
            rute: '/apoteker/stok',
          ),
        );
      }

      final hariH = DateTime(tgl.year, tgl.month, tgl.day, jam);
      if (hariH.isAfter(now)) {
        hasil.add(
          RencanaNotifikasi(
            id: exp * 10 + 2,
            waktu: hariH,
            judul: 'Batch kedaluwarsa hari ini',
            isi: '$jumlah batch obat kedaluwarsa hari ini. Periksa stok.',
            rute: '/apoteker/stok',
          ),
        );
      }
    }

    hasil.sort((a, b) => a.waktu.compareTo(b.waktu));
    return hasil.take(maks).toList();
        // SEMENTARA, hanya untuk uji. Hapus setelah selesai.
    hasil.add(
      RencanaNotifikasi(
        id: 999000001,
        waktu: now.add(const Duration(minutes: 2)),
        judul: 'Uji alarm stok',
        isi: 'Jika ini muncul, alarm terjadwal berfungsi.',
        rute: '/apoteker/stok',
      ),
    );
    return hasil.take(maks).toList();
  }
}