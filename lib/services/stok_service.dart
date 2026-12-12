import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ketersediaan.dart';
import '../models/stok_obat.dart';

/// Akses data stok di Firestore. UI tidak boleh memakai Firestore langsung.
class StokService {
  StokService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _stok(String apotekId) =>
      _firestore.collection('apotek').doc(apotekId).collection('stok');

  DocumentReference<Map<String, dynamic>> _ketersediaan(
    String apotekId,
    String obatId,
  ) {
    return _firestore
        .collection('ketersediaan')
        .doc(Ketersediaan.docId(apotekId, obatId));
  }

  /// ID unik untuk batch baru.
  String newBatchId() => _firestore.collection('apotek').doc().id;

  /// Seluruh stok satu apotek, dipetakan berdasarkan `obatId`.
  /// Dokumen rusak dilewati.
  Stream<Map<String, StokObat>> watchAll(String apotekId) {
    return _stok(apotekId).snapshots().map((snapshot) {
      final result = <String, StokObat>{};
      for (final doc in snapshot.docs) {
        try {
          result[doc.id] = StokObat.fromFirestore(doc);
        } on FormatException catch (e) {
          debugPrint('[StokService] Dokumen stok dilewati (${doc.id}): $e');
        }
      }
      return result;
    });
  }

  /// Stok satu obat; kosong jika belum pernah diisi.
  Stream<StokObat> watchOne(String apotekId, String obatId) {
    return _stok(apotekId).doc(obatId).snapshots().map(
          (doc) => doc.exists
              ? StokObat.fromFirestore(doc)
              : StokObat(obatId: obatId),
        );
  }

  /// Membaca stok, menerapkan [change], lalu menulis stok DAN ringkasan
  /// ketersediaannya dalam satu transaksi. [change] harus fungsi murni
  /// karena bisa dijalankan ulang jika terjadi konflik.
  Future<void> mutate(
    String apotekId,
    String obatId,
    StokObat Function(StokObat current) change,
  ) {
    final stokRef = _stok(apotekId).doc(obatId);
    final ketersediaanRef = _ketersediaan(apotekId, obatId);

    return _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(stokRef);
      final current = snapshot.exists
          ? StokObat.fromFirestore(snapshot)
          : StokObat(obatId: obatId);
      final next = change(current);

      tx
        ..set(stokRef, {
          ...next.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        ..set(ketersediaanRef, {
          ...Ketersediaan.fromStok(apotekId, next).toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
    });
  }

  /// Membuat ulang ringkasan ketersediaan dari seluruh stok apotek.
  /// Dipakai untuk stok yang dibuat sebelum fitur ketersediaan ada.
  /// Mengembalikan jumlah obat yang disinkronkan.
  Future<int> sinkronkan(String apotekId) async {
    final snapshot = await _stok(apotekId).get();

    var batch = _firestore.batch();
    var pending = 0;
    var total = 0;

    for (final doc in snapshot.docs) {
      final StokObat stok;
      try {
        stok = StokObat.fromFirestore(doc);
      } on FormatException catch (e) {
        debugPrint('[StokService] Sinkron dilewati (${doc.id}): $e');
        continue;
      }

      batch.set(_ketersediaan(apotekId, doc.id), {
        ...Ketersediaan.fromStok(apotekId, stok).toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      pending++;
      total++;

      // Batas Firestore 500 operasi per batch; sisakan ruang.
      if (pending >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        pending = 0;
      }
    }

    if (pending > 0) await batch.commit();
    return total;
  }
}

final stokServiceProvider = Provider<StokService>((ref) => StokService());