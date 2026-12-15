import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/ketersediaan.dart';
import 'package:halobat/models/stok_obat.dart';
import 'package:halobat/utils/formatters.dart';
import 'package:halobat/utils/validators.dart';

void main() {
  const stok = StokObat(
    obatId: 'o1',
    harga: 5000,
    batches: [
      Batch(id: 'a', nomorLot: 'A', kedaluwarsa: 20280101, jumlah: 10),
    ],
  );
  final now = DateTime(2026, 12, 15);

  test('harga ikut terbawa saat stok berubah', () {
    final batchBaru =
        const Batch(id: 'b', nomorLot: 'B', kedaluwarsa: 20280201, jumlah: 5);
    expect(stok.withBatch(batchBaru).harga, 5000);
    expect(stok.withoutBatch('a').harga, 5000);
    expect(stok.issueFefo(3, now).harga, 5000);
    expect(stok.withHarga(7000).harga, 7000);
    expect(stok.toMap()['harga'], 5000);
  });

  test('ketersediaan membawa harga dari stok', () {
    expect(Ketersediaan.fromStok('apt', stok).harga, 5000);
    expect(Ketersediaan.fromStok('apt', stok).toMap()['harga'], 5000);
  });

  test('validator harga', () {
    expect(Validators.hargaObat('12500'), isNull);
    expect(Validators.hargaObat(''), isNotNull);
    expect(Validators.hargaObat('abc'), isNotNull);
    expect(Validators.hargaObat('0'), isNotNull);
    expect(Validators.hargaObat('100000001'), isNotNull);
  });

  test('format rupiah', () {
    expect(Formatters.rupiah(0), 'Rp 0');
    expect(Formatters.rupiah(12500), 'Rp 12.500');
    expect(Formatters.rupiah(1500000), 'Rp 1.500.000');
  });
}