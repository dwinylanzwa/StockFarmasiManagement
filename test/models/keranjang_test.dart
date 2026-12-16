import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/keranjang.dart';
import 'package:halobat/providers/current_user_provider.dart';
import 'package:halobat/providers/keranjang_provider.dart';

KeranjangItem _item(String id, {int harga = 1000, int jumlah = 1}) {
  return KeranjangItem(
    obatId: id,
    nama: 'Obat $id',
    harga: harga,
    jumlah: jumlah,
    wajibResep: false,
  );
}

void main() {
  group('Keranjang', () {
    test('subtotal, total jumlah, dan reset saat kosong', () {
      var k = const Keranjang()
          .dengan(apotekId: 'a', apotekNama: 'A', item: _item('o1', harga: 2000, jumlah: 2))
          .dengan(apotekId: 'a', apotekNama: 'A', item: _item('o2', harga: 500, jumlah: 4));
      expect(k.subtotal, 6000);
      expect(k.totalJumlah, 6);

      k = k.ubahJumlah('o1', 3);
      expect(k.subtotal, 8000);

      k = k.hapus('o1').hapus('o2');
      expect(k.kosong, isTrue);
      expect(k.apotekId, isNull);
    });

    test('jumlah 0 menghapus item dan harga dapat diperbarui', () {
      var k = const Keranjang()
          .dengan(apotekId: 'a', apotekNama: 'A', item: _item('o1'));
      k = k.perbaruiHarga('o1', 1500);
      expect(k.items.single.harga, 1500);
      expect(k.ubahJumlah('o1', 0).kosong, isTrue);
    });

    test('JSON saling kembali dan data rusak ditolak', () {
      final k = const Keranjang().dengan(
        apotekId: 'a',
        apotekNama: 'Apotek A',
        item: _item('o1', jumlah: 2),
      );
      expect(Keranjang.fromJson(k.toJson()), k);
      expect(() => Keranjang.fromJson({'items': 1}), throwsFormatException);
      expect(
        () => Keranjang.fromJson({
          'apotekId': 'a',
          'apotekNama': 'A',
          'items': [
            {'obatId': 'o', 'nama': 'x', 'harga': -1, 'jumlah': 1, 'wajibResep': false},
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('KeranjangNotifier.tambah', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [currentUserProvider.overrideWith((ref) => null)],
      );
      addTearDown(container.dispose);
    });

    TambahHasil tambah({
      String apotek = 'a',
      String obat = 'o1',
      int harga = 1000,
      int jumlah = 1,
      int stok = 10,
    }) {
      return container.read(keranjangProvider.notifier).tambah(
            apotekId: apotek,
            apotekNama: 'Apotek $apotek',
            obatId: obat,
            nama: 'Obat $obat',
            harga: harga,
            wajibResep: false,
            jumlah: jumlah,
            stokTersedia: stok,
          );
    }

    test('berhasil dan jumlah menumpuk untuk obat yang sama', () {
      expect(tambah(jumlah: 2), TambahHasil.berhasil);
      expect(tambah(jumlah: 3), TambahHasil.berhasil);
      expect(container.read(keranjangProvider).jumlahDi('o1'), 5);
    });

    test('stok habis atau harga belum ada ditolak', () {
      expect(tambah(stok: 0), TambahHasil.tidakTersedia);
      expect(tambah(harga: 0), TambahHasil.tidakTersedia);
      expect(container.read(keranjangProvider).kosong, isTrue);
    });

    test('apotek berbeda ditolak sampai keranjang dikosongkan', () {
      tambah();
      expect(tambah(apotek: 'b'), TambahHasil.apotekBerbeda);
      expect(container.read(keranjangProvider).apotekId, 'a');

      container.read(keranjangProvider.notifier).kosongkan();
      expect(tambah(apotek: 'b'), TambahHasil.berhasil);
    });

    test('jumlah dibatasi stok dan tidak melebihinya', () {
      expect(tambah(jumlah: 5, stok: 3), TambahHasil.dibatasi);
      expect(container.read(keranjangProvider).jumlahDi('o1'), 3);
      // Sudah di batas: tidak berubah.
      expect(tambah(stok: 3), TambahHasil.dibatasi);
      expect(container.read(keranjangProvider).jumlahDi('o1'), 3);
    });
  });
}