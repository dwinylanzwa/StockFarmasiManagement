import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/errors/admin_exception.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/stok_obat.dart';

Batch _batch(String id, int exp, int qty) =>
    Batch(id: id, nomorLot: 'LOT-$id', kedaluwarsa: exp, jumlah: qty);

Map<String, int> _qty(StokObat stok) =>
    {for (final b in stok.batches) b.id: b.jumlah};

void main() {
  final now = DateTime(2026, 11, 30);

  // a: aman, b: segera (15 hari), c: sudah kedaluwarsa.
  final stok = StokObat(
    obatId: 'o1',
    batches: [
      _batch('a', 20270601, 10),
      _batch('b', 20261215, 5),
      _batch('c', 20261101, 50),
    ],
  );

  group('status dan jumlah', () {
    test('status batch', () {
      expect(_batch('x', 20261101, 1).statusAt(now), BatchStatus.expired);
      expect(_batch('x', 20261130, 1).statusAt(now), BatchStatus.segera);
      expect(_batch('x', 20261215, 1).statusAt(now), BatchStatus.segera);
      expect(_batch('x', 20270601, 1).statusAt(now), BatchStatus.aman);
    });

    test('tersedia tidak menghitung batch kedaluwarsa', () {
      expect(stok.tersedia(now), 15);
      expect(stok.totalFisik, 65);
    });

    test('urutan FEFO berdasarkan tanggal kedaluwarsa', () {
      expect(stok.fefoBatches.map((b) => b.id), ['c', 'b', 'a']);
    });
  });

  group('issueFefo', () {
    test('mengambil dari batch yang paling cepat kedaluwarsa', () {
      final hasil = stok.issueFefo(8, now);
      // b (5) habis dan dihapus, a berkurang 3, c (kedaluwarsa) tidak disentuh.
      expect(_qty(hasil), {'a': 7, 'c': 50});
    });

    test('batch kedaluwarsa tidak pernah dikeluarkan', () {
      final hasil = stok.issueFefo(15, now);
      expect(_qty(hasil), {'c': 50});
    });

    test('ditolak jika melebihi stok tersedia', () {
      expect(
        () => stok.issueFefo(16, now),
        throwsA(isA<AdminActionException>()),
      );
    });

    test('jumlah nol atau negatif ditolak', () {
      expect(() => stok.issueFefo(0, now), throwsA(isA<AdminActionException>()));
      expect(() => stok.issueFefo(-1, now), throwsA(isA<AdminActionException>()));
    });

    test('objek asli tidak berubah', () {
      stok.issueFefo(8, now);
      expect(_qty(stok), {'a': 10, 'b': 5, 'c': 50});
    });
  });

  group('tambah dan hapus batch', () {
    test('withBatch menambah dan menolak id ganda', () {
      final next = stok.withBatch(_batch('d', 20280101, 3));
      expect(next.batches, hasLength(4));
      expect(
        () => stok.withBatch(_batch('a', 20280101, 3)),
        throwsA(isA<AdminActionException>()),
      );
    });

    test('withoutBatch menghapus dan menolak id tidak dikenal', () {
      expect(stok.withoutBatch('c').batches.map((b) => b.id), ['a', 'b']);
      expect(
        () => stok.withoutBatch('zzz'),
        throwsA(isA<AdminActionException>()),
      );
    });
  });

  test('toMap menyimpan lot, exp, dan qty per batch', () {
    final map = StokObat(obatId: 'o1', batches: [_batch('a', 20270601, 10)])
        .toMap();
    expect(map['obatId'], 'o1');
    expect(map['batches'], {
      'a': {'lot': 'LOT-a', 'exp': 20270601, 'qty': 10},
    });
  });
}