import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/edukasi.dart';
import 'package:halobat/models/edukasi_kategori.dart';
import 'package:halobat/utils/edukasi_filter.dart';

Edukasi _item(
  String judul, {
  String ringkasan = '',
  EdukasiKategori kategori = EdukasiKategori.umum,
}) {
  return Edukasi(
    id: judul,
    judul: judul,
    kategori: kategori,
    ringkasan: ringkasan,
    isi: 'Isi artikel contoh.',
    penulisNama: 'Apoteker',
    isActive: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

void main() {
  final list = [
    _item('Bahaya Penyalahgunaan Obat',
        kategori: EdukasiKategori.penyalahgunaan),
    _item('Cara Menyimpan Obat', ringkasan: 'Suhu dan kelembapan'),
    _item('Tips Hidup Sehat'),
  ];

  test('tanpa filter mengembalikan semua', () {
    expect(EdukasiFilter.apply(list), hasLength(3));
  });

  test('pencarian mencakup judul dan ringkasan, tanpa peka huruf besar', () {
    expect(EdukasiFilter.apply(list, query: 'BAHAYA').single.judul,
        'Bahaya Penyalahgunaan Obat');
    expect(EdukasiFilter.apply(list, query: 'kelembapan').single.judul,
        'Cara Menyimpan Obat');
  });

  test('filter kategori dan gabungan dengan pencarian', () {
    expect(
      EdukasiFilter.apply(list, kategori: EdukasiKategori.penyalahgunaan)
          .single
          .judul,
      'Bahaya Penyalahgunaan Obat',
    );
    expect(
      EdukasiFilter.apply(
        list,
        query: 'hidup',
        kategori: EdukasiKategori.penyalahgunaan,
      ),
      isEmpty,
    );
  });
}