import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/obat_golongan.dart';
import 'package:halobat/models/transaksi_stok.dart';
import 'package:halobat/utils/transaksi_filter.dart';

TransaksiStok _trx(
  String id, {
  String obat = 'Paracetamol',
  ObatGolongan golongan = ObatGolongan.bebas,
  TransaksiTipe tipe = TransaksiTipe.masuk,
  String alasan = '',
  String oleh = 'Budi',
  String lot = 'A1',
}) {
  return TransaksiStok(
    id: id,
    obatId: 'o-$id',
    obatNama: obat,
    golongan: golongan,
    tipe: tipe,
    jumlah: 1,
    rincian: [
      BatchMutasi(nomorLot: lot, kedaluwarsa: 20270101, jumlah: 1),
    ],
    alasan: alasan,
    oleh: 'u',
    olehNama: oleh,
    createdAt: DateTime(2026),
  );
}

void main() {
  final list = [
    _trx('1'),
    _trx(
      '2',
      obat: 'Morfin',
      golongan: ObatGolongan.narkotika,
      tipe: TransaksiTipe.keluar,
      alasan: 'Resep 123',
      oleh: 'Sari',
      lot: 'M9',
    ),
    _trx('3', tipe: TransaksiTipe.hapus, alasan: 'Kedaluwarsa'),
  ];

  test('tanpa filter mengembalikan semua', () {
    expect(TransaksiFilter.apply(list), hasLength(3));
  });

  test('filter jenis dan hanya diawasi', () {
    expect(
      TransaksiFilter.apply(list, tipe: TransaksiTipe.hapus).single.id,
      '3',
    );
    expect(TransaksiFilter.apply(list, hanyaDiawasi: true).single.id, '2');
  });

  test('pencarian mencakup obat, petugas, alasan, dan lot', () {
    expect(TransaksiFilter.apply(list, query: 'morf').single.id, '2');
    expect(TransaksiFilter.apply(list, query: 'SARI').single.id, '2');
    expect(TransaksiFilter.apply(list, query: 'resep').single.id, '2');
    expect(TransaksiFilter.apply(list, query: 'm9').single.id, '2');
    expect(TransaksiFilter.apply(list, query: 'tidak ada'), isEmpty);
  });
}