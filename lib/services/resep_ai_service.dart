import 'dart:typed_data';

import '../models/resep.dart';

/// Antarmuka pemeriksa resep. Implementasi sungguhan (OCR/ML) bisa
/// menggantikan [MockResepAiService] tanpa mengubah layar.
abstract class ResepAiService {
  Future<ResepAiHasil> periksa(Uint8List foto);
}

/// SIMULASI. Tidak membaca isi foto; hasil ditentukan dari ukuran dan
/// ringkasan byte supaya konsisten untuk foto yang sama.
class MockResepAiService implements ResepAiService {
  const MockResepAiService({
    this.paksaHasil,
    this.durasi = const Duration(milliseconds: 1200),
  });

  /// Untuk demo dan test: memaksa satu hasil tertentu.
  final HasilAiResep? paksaHasil;
  final Duration durasi;

  @override
  Future<ResepAiHasil> periksa(Uint8List foto) async {
    await Future<void>.delayed(durasi);
    final hasil = paksaHasil ?? _tentukan(foto);

    return switch (hasil) {
      HasilAiResep.terbaca => const ResepAiHasil(
          hasil: HasilAiResep.terbaca,
          catatan: 'Resep terbaca jelas. Apoteker tetap akan memeriksa dan '
              'menyetujui sebelum pesanan diproses.',
          temuan: [
            'Nama dokter terdeteksi (simulasi)',
            'Tanggal resep terdeteksi (simulasi)',
            'Daftar obat terdeteksi (simulasi)',
          ],
        ),
      HasilAiResep.perluPemeriksaan => const ResepAiHasil(
          hasil: HasilAiResep.perluPemeriksaan,
          catatan: 'Sebagian isi resep kurang jelas. Apoteker akan memeriksa '
              'secara manual.',
          temuan: [
            'Nama dokter terdeteksi (simulasi)',
            'Bagian dosis kurang jelas (simulasi)',
          ],
        ),
      HasilAiResep.tidakTerbaca => const ResepAiHasil(
          hasil: HasilAiResep.tidakTerbaca,
          catatan: 'Foto terlalu buram, gelap, atau kecil. Ambil ulang foto '
              'dengan cahaya cukup dan seluruh resep terlihat.',
        ),
    };
  }

  static HasilAiResep _tentukan(Uint8List foto) {
    if (foto.length < ResepLimits.minBytesTerbaca) {
      return HasilAiResep.tidakTerbaca;
    }
    var h = 17;
    for (var i = 0; i < foto.length; i += 97) {
      h = (h * 31 + foto[i]) & 0x7fffffff;
    }
    return switch (h % 5) {
      0 => HasilAiResep.perluPemeriksaan,
      1 => HasilAiResep.tidakTerbaca,
      _ => HasilAiResep.terbaca,
    };
  }
}