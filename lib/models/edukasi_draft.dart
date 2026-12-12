import 'edukasi_kategori.dart';

/// Batas panjang field edukasi. Harus sama dengan `firestore.rules`.
abstract final class EdukasiLimits {
  static const int judul = 120;
  static const int ringkasan = 300;
  static const int isi = 10000;
}

/// Input form artikel (tanpa id, penulis, status, dan timestamp).
class EdukasiDraft {
  const EdukasiDraft({
    required this.judul,
    required this.kategori,
    required this.isi,
    this.ringkasan = '',
  });

  final String judul;
  final EdukasiKategori kategori;
  final String ringkasan;
  final String isi;

  Map<String, Object?> toMap() {
    return {
      'judul': judul.trim(),
      'kategori': kategori.value,
      'ringkasan': ringkasan.trim(),
      'isi': isi.trim(),
    };
  }
}