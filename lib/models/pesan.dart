import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'user_role.dart';

/// Satu pesan di dalam konsultasi
/// (Firestore: `konsultasi/{id}/pesan/{pesanId}`).
class Pesan extends Equatable {
  const Pesan({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.teks,
    required this.createdAt,
  });

  /// Melempar [FormatException] jika role pengirim tidak valid.
  factory Pesan.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) throw FormatException('Dokumen pesan ${doc.id} kosong');

    return Pesan(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      senderRole: UserRole.fromValue(data['senderRole'] as String? ?? ''),
      teks: data['teks'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  final String id;
  final String senderId;
  final UserRole senderRole;
  final String teks;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, senderId, senderRole, teks, createdAt];
}