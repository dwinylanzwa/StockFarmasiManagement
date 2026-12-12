import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'edukasi_kategori.dart';

/// Artikel edukasi (Firestore: koleksi `edukasi`).
class Edukasi extends Equatable {
  const Edukasi({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.ringkasan,
    required this.isi,
    required this.penulisNama,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Melempar [FormatException] jika kategori tidak valid.
  factory Edukasi.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) throw FormatException('Dokumen edukasi ${doc.id} kosong');

    String text(String key) => data[key] as String? ?? '';

    final createdAt =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    return Edukasi(
      id: doc.id,
      judul: text('judul'),
      kategori: EdukasiKategori.fromValue(text('kategori')),
      ringkasan: text('ringkasan'),
      isi: text('isi'),
      penulisNama: text('penulisNama'),
      isActive: data['isActive'] as bool? ?? false,
      createdAt: createdAt,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? createdAt,
    );
  }

  final String id;
  final String judul;
  final EdukasiKategori kategori;
  final String ringkasan;
  final String isi;
  final String penulisNama;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        id,
        judul,
        kategori,
        ringkasan,
        isi,
        penulisNama,
        isActive,
        createdAt,
        updatedAt,
      ];
}