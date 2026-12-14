import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/apotek.dart';
import 'package:halobat/models/apotek_penyedia.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/hari.dart';
import 'package:halobat/models/jadwal_operasional.dart';
import 'package:halobat/models/ketersediaan.dart';
import 'package:halobat/models/koordinat.dart';
import 'package:halobat/models/stok_obat.dart';

// Senin, 30 November 2026, 10.00.
final _now = DateTime(2026, 11, 30, 10);

Batch _batch(String id, int exp, int qty) =>
    Batch(id: id, nomorLot: 'LOT-$id', kedaluwarsa: exp, jumlah: qty);

Apotek _apotek(
  String id, {
  String? nama,
  bool aktif = true,
  JadwalOperasional jadwal = JadwalOperasional.standar,
}) {
  return Apotek(
    id: id,
    nama: nama ?? 'Apotek $id',
    alamat: 'Jl. Contoh',
    telepon: '',
    jadwal: jadwal,
    latitude: 3.59,
    longitude: 98.67,
    isActive: aktif,
    createdAt: DateTime(2024),
    updatedAt: DateTime(2024),
  );
}

Apotek _apotekDi(String id, double lat, double lng, {String? nama}) {
  return Apotek(
    id: id,
    nama: nama ?? 'Apotek $id',
    alamat: 'Jl. Contoh',
    telepon: '',
    jadwal: JadwalOperasional.standar,
    latitude: lat,
    longitude: lng,
    isActive: true,
    createdAt: DateTime(2024),
    updatedAt: DateTime(2024),
  );
}

Ketersediaan _ketersediaan(String apotekId, List<SebaranBatch> sebaran) {
  return Ketersediaan(apotekId: apotekId, obatId: 'o1', sebaran: sebaran);
}

void main() {
  group('Ketersediaan.fromStok', () {
    test('menggabungkan per tanggal, membuang jumlah 0, dan tanpa lot', () {
      final stok = StokObat(
        obatId: 'o1',
        batches: [
          _batch('a', 20270601, 10),
          _batch('b', 20270601, 5),
          _batch('c', 20261215, 3),
          _batch('d', 20280101, 0),
        ],
      );
      final hasil = Ketersediaan.fromStok('apt1', stok);

      expect(hasil.sebaran, const [
        SebaranBatch(kedaluwarsa: 20261215, jumlah: 3),
        SebaranBatch(kedaluwarsa: 20270601, jumlah: 15),
      ]);
      expect(hasil.toMap().toString(), isNot(contains('LOT')));
    });

    test('docId menggabungkan apotek dan obat', () {
      expect(Ketersediaan.docId('apt1', 'o1'), 'apt1_o1');
    });
  });

  group('tersedia dan kedaluwarsaTerdekat', () {
    final k = _ketersediaan('apt1', const [
      SebaranBatch(kedaluwarsa: 20261101, jumlah: 50), // sudah lewat
      SebaranBatch(kedaluwarsa: 20261130, jumlah: 4), // hari ini, masih berlaku
      SebaranBatch(kedaluwarsa: 20270601, jumlah: 10),
    ]);

    test('batch kedaluwarsa tidak dihitung', () {
      expect(k.tersedia(_now), 14);
    });

    test('kedaluwarsa terdekat melewati batch yang sudah lewat', () {
      expect(k.kedaluwarsaTerdekat(_now), DateTime(2026, 11, 30));
    });

    test('semua kedaluwarsa menghasilkan 0 dan null', () {
      final habis = _ketersediaan('apt1', const [
        SebaranBatch(kedaluwarsa: 20261101, jumlah: 9),
      ]);
      expect(habis.tersedia(_now), 0);
      expect(habis.kedaluwarsaTerdekat(_now), isNull);
    });
  });

  group('ApotekPenyedia.gabungkan', () {
    const ada = [SebaranBatch(kedaluwarsa: 20270601, jumlah: 10)];

    test('memfilter apotek nonaktif, tanpa stok, dan tidak dikenal', () {
      final hasil = ApotekPenyedia.gabungkan(
        apotek: [_apotek('a'), _apotek('b', aktif: false), _apotek('c')],
        ketersediaan: [
          _ketersediaan('a', ada),
          _ketersediaan('b', ada),
          _ketersediaan('c', const []),
          _ketersediaan('x', ada),
        ],
        now: _now,
      );
      expect(hasil.map((e) => e.apotek.id), ['a']);
      expect(hasil.single.tersedia, 10);
    });

    test('yang sedang buka diurutkan lebih dulu', () {
      const hanyaMinggu = JadwalOperasional(hari: {Hari.minggu});
      final hasil = ApotekPenyedia.gabungkan(
        apotek: [
          _apotek('a', nama: 'Aman', jadwal: hanyaMinggu),
          _apotek('b', nama: 'Zeta'),
        ],
        ketersediaan: [_ketersediaan('a', ada), _ketersediaan('b', ada)],
        now: _now,
      );
      expect(hasil.map((e) => e.apotek.id), ['b', 'a']);
      expect(hasil.first.sedangBuka, isTrue);
      expect(hasil.last.sedangBuka, isFalse);
    });
  });

    group('urutan berdasarkan jarak', () {
    const ada = [SebaranBatch(kedaluwarsa: 20270601, jumlah: 10)];
    const pengguna = Koordinat(3.5952, 98.6722);

    test('tanpa lokasi, jarak null dan urutan menurut nama', () {
      final hasil = ApotekPenyedia.gabungkan(
        apotek: [
          _apotekDi('a', 3.60, 98.67, nama: 'Zeta'),
          _apotekDi('b', 3.70, 98.70, nama: 'Alfa'),
        ],
        ketersediaan: [_ketersediaan('a', ada), _ketersediaan('b', ada)],
        now: _now,
      );
      expect(hasil.map((e) => e.apotek.id), ['b', 'a']);
      expect(hasil.every((e) => e.jarakMeter == null), isTrue);
    });

    test('dengan lokasi, yang terdekat lebih dulu', () {
      final hasil = ApotekPenyedia.gabungkan(
        apotek: [
          _apotekDi('jauh', 3.90, 98.90, nama: 'Alfa'),
          _apotekDi('dekat', 3.596, 98.673, nama: 'Zeta'),
        ],
        ketersediaan: [_ketersediaan('jauh', ada), _ketersediaan('dekat', ada)],
        now: _now,
        lokasi: pengguna,
      );
      expect(hasil.map((e) => e.apotek.id), ['dekat', 'jauh']);
      expect(hasil.first.jarakMeter, lessThan(hasil.last.jarakMeter!));
    });

    test('apotek yang sedang buka tetap didahulukan walau lebih jauh', () {
      const hanyaMinggu = JadwalOperasional(hari: {Hari.minggu});
      final dekatTutup = Apotek(
        id: 'dekat',
        nama: 'Dekat',
        alamat: 'Jl. Contoh',
        telepon: '',
        jadwal: hanyaMinggu,
        latitude: 3.596,
        longitude: 98.673,
        isActive: true,
        createdAt: DateTime(2024),
        updatedAt: DateTime(2024),
      );
      final hasil = ApotekPenyedia.gabungkan(
        apotek: [dekatTutup, _apotekDi('jauh', 3.90, 98.90)],
        ketersediaan: [_ketersediaan('dekat', ada), _ketersediaan('jauh', ada)],
        now: _now, // Senin: 'dekat' tutup, 'jauh' buka
        lokasi: pengguna,
      );
      expect(hasil.map((e) => e.apotek.id), ['jauh', 'dekat']);
    });
  });
}