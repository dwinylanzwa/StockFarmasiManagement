import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/pesanan.dart';
import 'package:halobat/utils/pesanan_langkah.dart';

Pesanan _p({
  StatusPesanan status = StatusPesanan.diproses,
  MetodeBayar metode = MetodeBayar.cod,
  bool resep = false,
}) {
  return Pesanan(
    id: 'abc123xyz',
    userId: 'u',
    apotekId: 'a',
    apotekNama: 'Apotek',
    penerima: 'Budi',
    telepon: '081234567890',
    alamat: 'Jl. Merdeka No. 1',
    catatan: '',
    items: const [],
    subtotal: 1000,
    ongkir: 0,
    total: 1000,
    metode: metode,
    status: status,
    statusResep: resep ? StatusResep.menunggu : StatusResep.tidakPerlu,
    resepAi: null,
    sudahBayar: false,
    alasanBatal: '',
  );
}

void main() {
  test('langkah mengikuti metode bayar dan resep', () {
    expect(PesananLangkah.untuk(_p()).map((s) => s.kode), [
      'diproses', 'dikemas', 'dalamPengiriman', 'selesai',
    ]);
    expect(
      PesananLangkah.untuk(_p(metode: MetodeBayar.qris, resep: true))
          .map((s) => s.kode),
      [
        'menungguPembayaran', 'menungguVerifikasiResep', 'diproses',
        'dikemas', 'dalamPengiriman', 'selesai',
      ],
    );
  });

  test('indeks langkah saat ini, dan -1 jika dibatalkan', () {
    expect(PesananLangkah.indeks(_p(status: StatusPesanan.dikemas)), 1);
    expect(PesananLangkah.indeks(_p(status: StatusPesanan.dibatalkan)), -1);
  });
}