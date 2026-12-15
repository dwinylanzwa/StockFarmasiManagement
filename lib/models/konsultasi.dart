import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'konsultasi_status.dart';

/// Batas panjang konsultasi. Harus sama dengan `firestore.rules`.
abstract final class KonsultasiLimits {
  static const int topik = 100;
  static const int pesan = 2000;

  /// Panjang pratinjau pesan terakhir di daftar (Rules mengizinkan ≤ 200).
  static const int preview = 120;
}

/// Metadata satu konsultasi (Firestore: koleksi `konsultasi`).
/// Isi pesan ada di sub-koleksi `pesan`.
class Konsultasi extends Equatable {
  const Konsultasi({
    required this.id,
    required this.penggunaId,
    required this.penggunaNama,
    required this.topik,
    required this.status,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.createdAt,
    required this.updatedAt,
    this.apotekerId,
    this.apotekerNama,
    this.lastSenderId = '',
  });

  /// Melempar [FormatException] jika status tidak valid.
  factory Konsultasi.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw FormatException('Dokumen konsultasi ${doc.id} kosong');
    }

    String text(String key) => data[key] as String? ?? '';

    // Timestamp bernilai null sesaat setelah ditulis (server timestamp
    // belum terisi), maka diberi fallback.
    final createdAt =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    return Konsultasi(
      id: doc.id,
      penggunaId: text('penggunaId'),
      penggunaNama: text('penggunaNama'),
      apotekerId: data['apotekerId'] as String?,
      apotekerNama: data['apotekerNama'] as String?,
      topik: text('topik'),
      status: KonsultasiStatus.fromValue(text('status')),
      lastSenderId: text('lastSenderId'),
      lastMessage: text('lastMessage'),
      lastMessageAt:
          (data['lastMessageAt'] as Timestamp?)?.toDate() ?? createdAt,
      createdAt: createdAt,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? createdAt,
    );
  }

  final String id;
  final String penggunaId;
  final String penggunaNama;

  /// `null` selama status masih [KonsultasiStatus.menunggu].
  final String? apotekerId;
  final String? apotekerNama;
  final String topik;
  final KonsultasiStatus status;
  final String lastSenderId;
  final String lastMessage;
  final DateTime lastMessageAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Memotong [text] menjadi pratinjau untuk daftar.
  static String preview(String text) {
    final trimmed = text.trim();
    return trimmed.length > KonsultasiLimits.preview
        ? '${trimmed.substring(0, KonsultasiLimits.preview)}…'
        : trimmed;
  }

  @override
  List<Object?> get props => [
        id,
        penggunaId,
        penggunaNama,
        apotekerId,
        apotekerNama,
        topik,
        status,
        lastSenderId,
        lastMessage,
        lastMessageAt,
        createdAt,
        updatedAt,
      ];
}