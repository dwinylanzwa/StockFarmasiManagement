import '../models/edukasi.dart';
import '../models/edukasi_kategori.dart';

/// Penyaringan daftar artikel di sisi klien.
abstract final class EdukasiFilter {
  /// Menyaring berdasarkan [query] (judul atau ringkasan, tidak peka huruf
  /// besar/kecil) dan [kategori] (`null` = semua).
  static List<Edukasi> apply(
    List<Edukasi> list, {
    String query = '',
    EdukasiKategori? kategori,
  }) {
    final q = query.trim().toLowerCase();
    return list.where((item) {
      final matchesKategori = kategori == null || item.kategori == kategori;
      final matchesQuery = q.isEmpty ||
          item.judul.toLowerCase().contains(q) ||
          item.ringkasan.toLowerCase().contains(q);
      return matchesKategori && matchesQuery;
    }).toList();
  }
}