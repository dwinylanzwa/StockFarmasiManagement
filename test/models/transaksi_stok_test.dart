import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/obat_golongan.dart';
import 'package:halobat/models/stok_obat.dart';
import 'package:halobat/models/transaksi_stok.dart';

Batch _batch(String id, int exp, int qty) =>
    Batch(id: id, nomorLot: 'LOT-$id', kedaluwarsa: exp, jumlah: qty);

void main() {
  group('cekAlasan', () {
    test('barang masuk: alasan opsional', () {
      expect(
        TransaksiStok.cekAlasan(ObatGolongan.narkotika, TransaksiTipe.masuk, ''),
        isNull,
      );
    });

    test('hapus batch: selalu wajib', () {
      for (final golongan in ObatGolongan.values) {
        expect(
          TransaksiStok.cekAlasan(golongan, TransaksiTipe.hapus, ' '),
          isNotNull,
        );
        expect(
          TransaksiStok.cekAlasan(golongan, TransaksiTipe.hapus, 'Rusak'),
          isNull,
        );
      }
    });

    test('barang keluar: wajib hanya untuk narkotika dan psikotropika', () {
      for (final golongan in ObatGolongan.values) {
        final hasil =
            TransaksiStok.cekAlasan(golongan, TransaksiTipe.keluar, '');
        expect(hasil != null, golongan.isControlled, reason: golongan.value);
      }
      expect(
        TransaksiStok.cekAlasan(
          ObatGolongan.narkotika,
          TransaksiTipe.keluar,
          'Resep 123',
        ),
        isNull,
      );
    });

    test('alasan terlalu panjang ditolak', () {
      expect(
        TransaksiStok.cekAlasan(
          ObatGolongan.bebas,
          TransaksiTipe.masuk,
          'a' * (TransaksiLimits.alasan + 1),
        ),
        isNotNull,
      );
    });
  });

  group('issueFefoDetailed', () {
    final now = DateTime(2026, 11, 30);
    final stok = StokObat(
      obatId: 'o1',
      batches: [
        _batch('a', 20270601, 10),
        _batch('b', 20261215, 5),
        _batch('c', 20261101, 50), // kedaluwarsa
      ],
    );

    test('rincian mengikuti urutan FEFO dan melewati batch kedaluwarsa', () {
      final hasil = stok.issueFefoDetailed(8, now);
      expect(hasil.rincian, const [
        BatchMutasi(nomorLot: 'LOT-b', kedaluwarsa: 20261215, jumlah: 5),
        BatchMutasi(nomorLot: 'LOT-a', kedaluwarsa: 20270601, jumlah: 3),
      ]);
      expect(hasil.rincian.fold<int>(0, (s, r) => s + r.jumlah), 8);
    });

    test('issueFefo memberi stok yang sama dengan versi rinci', () {
      expect(stok.issueFefo(8, now), stok.issueFefoDetailed(8, now).stok);
    });
  });

  test('BatchMutasi toMap dan fromMap saling kembali', () {
    const mutasi =
        BatchMutasi(nomorLot: 'A1', kedaluwarsa: 20270101, jumlah: 4);
    expect(BatchMutasi.fromMap(mutasi.toMap()), mutasi);
    expect(
      () => BatchMutasi.fromMap({'lot': 1}),
      throwsFormatException,
    );
  });
}