import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../models/konsultasi.dart';
import '../models/konsultasi_status.dart';
import '../models/pesan.dart';
import '../models/user_role.dart';

/// Akses data konsultasi dan pesan di Firestore.
/// UI tidak boleh memakai Firestore langsung.
class KonsultasiService {
  KonsultasiService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _konsultasi =>
      _firestore.collection('konsultasi');

  CollectionReference<Map<String, dynamic>> _pesan(String konsultasiId) =>
      _konsultasi.doc(konsultasiId).collection('pesan');

  /// Query WAJIB selaras dengan Security Rules (lihat tiga method di bawah).
  Stream<List<Konsultasi>> _watch(
    Query<Map<String, dynamic>> query,
    int Function(Konsultasi a, Konsultasi b) compare,
  ) {
    return query.snapshots().map((snapshot) {
      final list = <Konsultasi>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Konsultasi.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[KonsultasiService] Dokumen dilewati (${doc.id}): $e');
        }
      }
      list.sort(compare);
      return list;
    });
  }

  static int _terbaruDulu(Konsultasi a, Konsultasi b) =>
      b.lastMessageAt.compareTo(a.lastMessageAt);

  /// Konsultasi milik Pengguna, aktivitas terbaru di atas.
  Stream<List<Konsultasi>> watchMilikPengguna(String penggunaId) {
    return _watch(
      _konsultasi.where('penggunaId', isEqualTo: penggunaId),
      _terbaruDulu,
    );
  }

  /// Antrean untuk Apoteker: yang paling lama menunggu di atas.
  Stream<List<Konsultasi>> watchAntrean() {
    return _watch(
      _konsultasi.where('status', isEqualTo: KonsultasiStatus.menunggu.value),
      (a, b) => a.createdAt.compareTo(b.createdAt),
    );
  }

  /// Konsultasi yang ditangani Apoteker ini.
  Stream<List<Konsultasi>> watchDitangani(String apotekerId) {
    return _watch(
      _konsultasi.where('apotekerId', isEqualTo: apotekerId),
      _terbaruDulu,
    );
  }

  Stream<Konsultasi?> watchById(String id) {
    return _konsultasi.doc(id).snapshots().map(
          (doc) => doc.exists ? Konsultasi.fromFirestore(doc) : null,
        );
  }

  /// Pesan dalam satu konsultasi, urut dari yang paling lama.
  Stream<List<Pesan>> watchPesan(String konsultasiId) {
    return _pesan(konsultasiId).snapshots().map((snapshot) {
      final list = <Pesan>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Pesan.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[KonsultasiService] Pesan dilewati (${doc.id}): $e');
        }
      }
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    });
  }

  /// Membuat konsultasi beserta pesan pertamanya dalam satu batch.
  Future<String> buat({
    required String penggunaId,
    required String penggunaNama,
    required String topik,
    required String pesanAwal,
  }) async {
    final ref = _konsultasi.doc();
    final teks = pesanAwal.trim();

    final batch = _firestore.batch()
      ..set(ref, {
        'penggunaId': penggunaId,
        'penggunaNama': penggunaNama,
        'apotekerId': null,
        'apotekerNama': null,
        'topik': topik.trim(),
        'status': KonsultasiStatus.menunggu.value,
        'lastSenderId': penggunaId,
        'lastMessage': Konsultasi.preview(teks),
        'lastMessageAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(_pesan(ref.id).doc(), {
        'senderId': penggunaId,
        'senderRole': UserRole.pengguna.value,
        'teks': teks,
        'createdAt': FieldValue.serverTimestamp(),
      });
    await batch.commit();
    return ref.id;
  }

  /// Menulis pesan dan memperbarui pratinjau dalam satu batch.
  Future<void> kirimPesan({
    required String konsultasiId,
    required String senderId,
    required UserRole senderRole,
    required String teks,
  }) {
    final isi = teks.trim();
    final batch = _firestore.batch()
      ..set(_pesan(konsultasiId).doc(), {
        'senderId': senderId,
        'senderRole': senderRole.value,
        'teks': isi,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_konsultasi.doc(konsultasiId), {
        'lastSenderId': senderId,
        'lastMessage': Konsultasi.preview(isi),
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  }

  /// Apoteker mengambil konsultasi. Transaksi memastikan hanya satu
  /// Apoteker yang berhasil jika beberapa menekan bersamaan.
  Future<void> ambil(
    String id, {
    required String apotekerId,
    required String apotekerNama,
  }) {
    final ref = _konsultasi.doc(id);
    return _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists) {
        throw const AdminActionException('Konsultasi tidak ditemukan.');
      }
      if (snapshot.data()?['status'] != KonsultasiStatus.menunggu.value) {
        throw const AdminActionException(
          'Konsultasi ini sudah diambil apoteker lain.',
        );
      }
      tx.update(ref, {
        'status': KonsultasiStatus.diproses.value,
        'apotekerId': apotekerId,
        'apotekerNama': apotekerNama,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> selesaikan(String id) {
    return _konsultasi.doc(id).update({
      'status': KonsultasiStatus.selesai.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

final konsultasiServiceProvider = Provider<KonsultasiService>((ref) {
  return KonsultasiService();
});