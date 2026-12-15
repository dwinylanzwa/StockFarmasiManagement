import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/keranjang.dart';
import 'package:halobat/models/pesanan.dart';
import 'package:halobat/models/resep.dart';
import 'package:halobat/services/resep_ai_service.dart';
import 'package:halobat/utils/validators.dart';

Keranjang _keranjang({bool wajibResep = false, int harga = 20000, int jumlah = 2}) {
  return const Keranjang().dengan(
    apotekId: 'apt1',
    apotekNama: 'Apotek Satu',
    item: KeranjangItem(
      obatId: 'o1',
      nama: 'Obat Satu',
      harga: harga,
      jumlah: jumlah,
      wajibResep: wajibResep,
    ),
  );
}

Pesanan _baru(Keranjang k, MetodeBayar metode) {
  return Pesanan.baru(
    userId: 'u1',
    keranjang: k,
    penerima: ' Budi ',
    telepon: '081234567890',
    alamat: 'Jl. Merdeka No. 1, Medan',
    catatan: '',
    metode: metode,
    ai: k.adaWajibResep
        ? const ResepAiHasil(hasil: HasilAiResep.terbaca, catatan: 'ok')
        : null,
  );
}

void main() {
  group('StatusPesanan.awal', () {
    test('non-COD selalu menunggu pembayaran', () {
      for (final m in [
        MetodeBayar.transferBank,
        MetodeBayar.eWallet,
        MetodeBayar.qris,
      ]) {
        expect(
          StatusPesanan.awal(metode: m, adaResep: true),
          StatusPesanan.menungguPembayaran,
        );
      }
    });

    test('COD: verifikasi resep jika ada resep, selain itu diproses', () {
      expect(
        StatusPesanan.awal(metode: MetodeBayar.cod, adaResep: true),
        StatusPesanan.menungguVerifikasiResep,
      );
      expect(
        StatusPesanan.awal(metode: MetodeBayar.cod, adaResep: false),
        StatusPesanan.diproses,
      );
    });
  });

  group('Ongkir', () {
    test('flat di bawah batas, gratis di atas batas', () {
      expect(OngkirConfig.hitung(149999), OngkirConfig.tarifFlat);
      expect(OngkirConfig.hitung(150000), 0);
    });
  });

  group('Pesanan.baru', () {
    test('menghitung total dan merapikan teks', () {
      final p = _baru(_keranjang(), MetodeBayar.qris);
      expect(p.subtotal, 40000);
      expect(p.ongkir, OngkirConfig.tarifFlat);
      expect(p.total, 50000);
      expect(p.penerima, 'Budi');
      expect(p.statusResep, StatusResep.tidakPerlu);
      expect(p.resepAi, isNull);
    });

    test('pesanan wajib resep menandai resep menunggu', () {
      final p = _baru(_keranjang(wajibResep: true), MetodeBayar.cod);
      expect(p.statusResep, StatusResep.menunggu);
      expect(p.resepAi, HasilAiResep.terbaca);
      expect(p.status, StatusPesanan.menungguVerifikasiResep);
    });

    test('kunci toMap sama dengan daftar di firestore.rules', () {
      final map = _baru(_keranjang(), MetodeBayar.cod).toMap();
      expect(map.keys.toSet(), {
        'userId', 'apotekId', 'apotekNama', 'penerima', 'telepon', 'alamat',
        'catatan', 'items', 'subtotal', 'ongkir', 'total', 'metode', 'status',
        'statusResep', 'resepAi', 'sudahBayar', 'alasanBatal',
      });
      expect(map['resepAi'], '');
    });
  });

  group('MockResepAiService', () {
    const cepat = Duration.zero;

    test('foto terlalu kecil tidak terbaca', () async {
      final hasil = await const MockResepAiService(durasi: cepat)
          .periksa(Uint8List(1000));
      expect(hasil.hasil, HasilAiResep.tidakTerbaca);
    });

    test('hasil konsisten untuk foto yang sama', () async {
      final foto = Uint8List.fromList(
        List.generate(60000, (i) => (i * 7) % 251),
      );
      const ai = MockResepAiService(durasi: cepat);
      final a = await ai.periksa(foto);
      final b = await ai.periksa(foto);
      expect(a.hasil, b.hasil);
    });

    test('paksaHasil dihormati dan tidak terbaca memblokir lanjut', () async {
      final foto = Uint8List(50000);
      for (final h in HasilAiResep.values) {
        final ai = await MockResepAiService(paksaHasil: h, durasi: cepat)
            .periksa(foto);
        expect(ai.hasil, h);
        expect(
          ResepDraft(foto: foto, ai: ai).bolehLanjut,
          h != HasilAiResep.tidakTerbaca,
        );
      }
    });
  });

  group('Validator checkout', () {
    test('telepon', () {
      expect(Validators.teleponPesanan('081234567890'), isNull);
      expect(Validators.teleponPesanan('+6281234567890'), isNull);
      expect(Validators.teleponPesanan('12345'), isNotNull);
      expect(Validators.teleponPesanan('08abc'), isNotNull);
    });

    test('penerima dan alamat', () {
      expect(Validators.penerima('A'), isNotNull);
      expect(Validators.penerima('Budi'), isNull);
      expect(Validators.alamatPengiriman('Jl. Pendek'), isNotNull);
      expect(Validators.alamatPengiriman('Jl. Merdeka No. 1, Medan'), isNull);
    });
  });
}