import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ketersediaan.dart';

/// Membaca ringkasan ketersediaan obat di semua apotek (read-only).
/// Penulisan dilakukan `StokService` bersama perubahan stok.
class KetersediaanService {
  KetersediaanService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Ketersediaan satu obat di seluruh apotek, realtime. Dokumen rusak
  /// dilewati.
  Stream<List<Ketersediaan>> watchByObat(String obatId) {
    return _firestore
        .collection('ketersediaan')
        .where('obatId', isEqualTo: obatId)
        .snapshots()
        .map((snapshot) {
      final list = <Ketersediaan>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Ketersediaan.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[KetersediaanService] Dilewati (${doc.id}): $e');
        }
      }
      return list;
    });
  }

  /// Ketersediaan satu obat di satu apotek, realtime. `null` jika belum
  /// ada atau dokumennya rusak.
  Stream<Ketersediaan?> watchOne(String apotekId, String obatId) {
    return _firestore
        .collection('ketersediaan')
        .doc(Ketersediaan.docId(apotekId, obatId))
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      try {
        return Ketersediaan.fromFirestore(doc);
      } on FormatException catch (e) {
        debugPrint('[KetersediaanService] Dilewati (${doc.id}): $e');
        return null;
      }
    });
  }
}

final ketersediaanServiceProvider = Provider<KetersediaanService>((ref) {
  return KetersediaanService();
});