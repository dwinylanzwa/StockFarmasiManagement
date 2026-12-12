import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/edukasi.dart';
import '../models/edukasi_draft.dart';

/// Akses data artikel edukasi di Firestore.
class EdukasiService {
  EdukasiService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _edukasi =>
      _firestore.collection('edukasi');

  /// Artikel terbaru di atas. [activeOnly] `true` untuk Pengguna: query
  /// WAJIB memfilter `isActive` agar sesuai Security Rules. Dokumen rusak
  /// dilewati.
  Stream<List<Edukasi>> watchEdukasi({required bool activeOnly}) {
    final Query<Map<String, dynamic>> query =
        activeOnly ? _edukasi.where('isActive', isEqualTo: true) : _edukasi;

    return query.snapshots().map((snapshot) {
      final list = <Edukasi>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Edukasi.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[EdukasiService] Dokumen dilewati (${doc.id}): $e');
        }
      }
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<Edukasi?> watchById(String id) {
    return _edukasi.doc(id).snapshots().map(
          (doc) => doc.exists ? Edukasi.fromFirestore(doc) : null,
        );
  }

  Future<String> create(
    EdukasiDraft draft, {
    required String createdByUid,
    required String penulisNama,
  }) async {
    final ref = _edukasi.doc();
    await ref.set({
      ...draft.toMap(),
      'penulisNama': penulisNama,
      'isActive': true,
      'createdBy': createdByUid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(String id, EdukasiDraft draft) {
    return _edukasi.doc(id).update({
      ...draft.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setActive(String id, {required bool isActive}) {
    return _edukasi.doc(id).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

final edukasiServiceProvider = Provider<EdukasiService>((ref) {
  return EdukasiService();
});