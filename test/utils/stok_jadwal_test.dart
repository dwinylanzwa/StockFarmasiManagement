import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/stok_obat.dart';
import 'package:halobat/utils/stok_jadwal.dart';

Batch _b(String id, int exp, {int qty = 5}) =>
    Batch(id: id, nomorLot: id, kedaluwarsa: exp, jumlah: qty);

void main() {
  final now = DateTime(2026, 12, 15, 10);

  test('menjadwalkan H-30 dan hari-H pukul 07.00 digabung per tanggal', () {
    final stok = {
      'o1': StokObat(obatId: 'o1', batches: [_b('a', 20270301), _b('b', 20270301)]),
    };
    final rencana = StokJadwal.rencana(stok, now);

    expect(rencana.map((r) => r.id), [202703011, 202703012]);
    expect(rencana.first.waktu, DateTime(2027, 1, 30, 7));
    expect(rencana.last.waktu, DateTime(2027, 3, 1, 7));
    expect(rencana.first.isi, contains('2 batch'));
  });

  test('yang sudah lewat tidak dijadwalkan', () {
    final stok = {
      'o1': StokObat(obatId: 'o1', batches: [_b('a', 20261101)]),
    };
    expect(StokJadwal.rencana(stok, now), isEmpty);
  });

  test('batch dengan jumlah 0 diabaikan', () {
    final stok = {
      'o1': StokObat(obatId: 'o1', batches: [_b('a', 20270301, qty: 0)]),
    };
    expect(StokJadwal.rencana(stok, now), isEmpty);
  });

  test('H-30 yang sudah lewat dilewati, hari-H tetap dijadwalkan', () {
    final stok = {
      'o1': StokObat(obatId: 'o1', batches: [_b('a', 20260105)]),
    };
    expect(StokJadwal.rencana(stok, now).map((r) => r.id), [202601052]);
  });
}