import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../models/ketersediaan.dart';
import '../models/obat_golongan.dart';
import '../models/pesanan.dart';
import '../models/stok_obat.dart';
import '../models/transaksi_stok.dart';

/// Hasil sebuah perubahan stok: stok baru beserta catatan transaksinya.
class StokChange {
  const StokChange({
    required this.stok,
    required this.tipe,
    required this.rincian,
  });

  final StokObat stok;
  final TransaksiTipe tipe;
  final List<BatchMutasi> rincian;
}

/// Akses data stok di Firestore. UI tidak boleh memakai Firestore langsung.
class StokService {
  StokService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _stok(String apotekId) =>
      _firestore.collection('apotek').doc(apotekId).collection('stok');

  CollectionReference<Map<String, dynamic>> _transaksi(String apotekId) =>
      _firestore.collection('apotek').doc(apotekId).collection('transaksi');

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

  /// Riwayat transaksi apotek, terbaru di atas (maksimal [limit]).
  /// Dokumen rusak dilewati.
  Stream<List<TransaksiStok>> watchTransaksi(
    String apotekId, {
    int limit = 200,
  }) {
    return _transaksi(apotekId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final list = <TransaksiStok>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(TransaksiStok.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[StokService] Transaksi dilewati (${doc.id}): $e');
        }
      }
      return list;
    });
  }

  /// Membaca stok, menerapkan [change], lalu menulis stok, ringkasan
  /// ketersediaan, DAN catatan riwayat dalam satu transaksi.
  ///
  /// [change] harus fungsi murni karena bisa dijalankan ulang jika terjadi
  /// konflik. Nama dan golongan obat dibaca di sini dari dokumen `obat`,
  /// bukan dari UI.
  Future<void> mutate(
    String apotekId,
    String obatId, {
    required StokChange Function(StokObat current) change,
    required String oleh,
    required String olehNama,
    String alasan = '',
  }) {
    final stokRef = _stok(apotekId).doc(obatId);
    final ketersediaanRef = _ketersediaan(apotekId, obatId);
    final obatRef = _firestore.collection('obat').doc(obatId);
    final transaksiRef = _transaksi(apotekId).doc();

    return _firestore.runTransaction<void>((tx) async {
      // Semua pembacaan harus sebelum penulisan.
      final obatSnapshot = await tx.get(obatRef);
      final obatData = obatSnapshot.data();
      if (!obatSnapshot.exists || obatData == null) {
        throw const AdminActionException('Obat tidak ditemukan.');
      }
      final obatNama = obatData['nama'] as String? ?? '';
      final golongan =
          ObatGolongan.fromValue(obatData['golongan'] as String? ?? '');

      final stokSnapshot = await tx.get(stokRef);
      final current = stokSnapshot.exists
          ? StokObat.fromFirestore(stokSnapshot)
          : StokObat(obatId: obatId);

      final result = change(current);

      final alasanError =
          TransaksiStok.cekAlasan(golongan, result.tipe, alasan);
      if (alasanError != null) throw AdminActionException(alasanError);

      final total = result.rincian.fold<int>(0, (sum, r) => sum + r.jumlah);

      tx
        ..set(stokRef, {
          ...result.stok.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        ..set(ketersediaanRef, {
          ...Ketersediaan.fromStok(apotekId, result.stok).toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        ..set(transaksiRef, {
          'obatId': obatId,
          'obatNama': obatNama,
          'golongan': golongan.value,
          'tipe': result.tipe.value,
          'jumlah': total,
          'rincian': result.rincian.map((r) => r.toMap()).toList(),
          'alasan': alasan.trim(),
          'oleh': oleh,
          'olehNama': olehNama,
          'createdAt': FieldValue.serverTimestamp(),
        });
    });
  }

    /// Mengatur harga jual satu obat di apotek ini. Menulis stok dan ringkasan
  /// ketersediaan dalam satu transaksi. Tidak membuat catatan riwayat
  /// karena jumlah stok tidak berubah.
  Future<void> aturHarga(String apotekId, String obatId, int harga) {
    final stokRef = _stok(apotekId).doc(obatId);
    final ketersediaanRef = _ketersediaan(apotekId, obatId);

    return _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(stokRef);
      final current = snapshot.exists
          ? StokObat.fromFirestore(snapshot)
          : StokObat(obatId: obatId);
      final next = current.withHarga(harga);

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

  /// Mengemas pesanan: mengurangi stok tiap item dengan aturan FEFO,
  /// menulis ringkasan ketersediaan dan riwayat transaksi, lalu mengubah
  /// status pesanan menjadi Dikemas. Semuanya dalam SATU transaksi: jika
  /// salah satu item stoknya kurang, tidak ada yang berubah.
  Future<void> kemasPesanan({
    required String pesananId,
    required String oleh,
    required String olehNama,
    required DateTime now,
  }) {
    final pesananRef = _firestore.collection('pesanan').doc(pesananId);

    return _firestore.runTransaction<void>((tx) async {
      final pesananSnap = await tx.get(pesananRef);
      if (!pesananSnap.exists) {
        throw const AdminActionException('Pesanan tidak ditemukan.');
      }
      final Pesanan pesanan;
      try {
        pesanan = Pesanan.fromFirestore(pesananSnap);
      } on FormatException {
        throw const AdminActionException('Data pesanan bermasalah.');
      }
      if (pesanan.status != StatusPesanan.diproses) {
        throw const AdminActionException(
          'Pesanan sudah tidak berstatus Diproses. Muat ulang halaman ini.',
        );
      }

      final apotekId = pesanan.apotekId;

      // Semua pembacaan harus sebelum penulisan.
      final obatSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      final stokSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in pesanan.items) {
        obatSnaps.add(
          await tx.get(_firestore.collection('obat').doc(item.obatId)),
        );
        stokSnaps.add(await tx.get(_stok(apotekId).doc(item.obatId)));
      }

      final keluar = <_KeluarItem>[];
      for (var i = 0; i < pesanan.items.length; i++) {
        final item = pesanan.items[i];
        final obatData = obatSnaps[i].data();
        if (obatData == null) {
          throw AdminActionException('${item.nama} tidak ada di katalog.');
        }
        final golongan =
            ObatGolongan.fromValue(obatData['golongan'] as String? ?? '');
        final stok = stokSnaps[i].exists
            ? StokObat.fromFirestore(stokSnaps[i])
            : StokObat(obatId: item.obatId);

        try {
          final hasil = stok.issueFefoDetailed(item.jumlah, now);
          keluar.add(
            _KeluarItem(
              obatId: item.obatId,
              obatNama: obatData['nama'] as String? ?? item.nama,
              golongan: golongan,
              stok: hasil.stok,
              rincian: hasil.rincian,
              jumlah: item.jumlah,
            ),
          );
        } on AdminActionException catch (e) {
          throw AdminActionException('${item.nama}: ${e.message}');
        }
      }

      final alasan = 'Pesanan #${pesananId.substring(0, 6).toUpperCase()}';
      for (final k in keluar) {
        tx
          ..set(_stok(apotekId).doc(k.obatId), {
            ...k.stok.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          ..set(_ketersediaan(apotekId, k.obatId), {
            ...Ketersediaan.fromStok(apotekId, k.stok).toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          ..set(_transaksi(apotekId).doc(), {
            'obatId': k.obatId,
            'obatNama': k.obatNama,
            'golongan': k.golongan.value,
            'tipe': TransaksiTipe.keluar.value,
            'jumlah': k.jumlah,
            'rincian': k.rincian.map((r) => r.toMap()).toList(),
            'alasan': alasan,
            'oleh': oleh,
            'olehNama': olehNama,
            'createdAt': FieldValue.serverTimestamp(),
          });
      }

      tx.update(pesananRef, {
        'status': StatusPesanan.dikemas.kode,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

final stokServiceProvider = Provider<StokService>((ref) => StokService());
class _KeluarItem {
  const _KeluarItem({
    required this.obatId,
    required this.obatNama,
    required this.golongan,
    required this.stok,
    required this.rincian,
    required this.jumlah,
  });

  final String obatId;
  final String obatNama;
  final ObatGolongan golongan;
  final StokObat stok;
  final List<BatchMutasi> rincian;
  final int jumlah;
}