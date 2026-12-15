import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../errors/pesanan_exception.dart';
import '../models/keranjang.dart';
import '../models/ketersediaan.dart';
import '../models/pesanan.dart';
import '../models/resep.dart';
import '../models/resep_foto.dart';
import '../utils/formatters.dart';

class PesananService {
  PesananService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _pesanan =>
      _firestore.collection('pesanan');

  /// Memastikan stok dan harga terbaru masih cocok dengan isi keranjang.
  Future<void> pastikanTersedia(
    String apotekId,
    List<KeranjangItem> items,
    DateTime now,
  ) async {
    final docs = await Future.wait([
      for (final i in items)
        _firestore
            .collection('ketersediaan')
            .doc(Ketersediaan.docId(apotekId, i.obatId))
            .get(),
    ]);

    for (var n = 0; n < items.length; n++) {
      final item = items[n];
      final doc = docs[n];
      if (!doc.exists) {
        throw PesananException(
          '${item.nama} tidak lagi tersedia di apotek ini.',
        );
      }

      final Ketersediaan data;
      try {
        data = Ketersediaan.fromFirestore(doc);
      } on FormatException {
        throw PesananException('Data ${item.nama} bermasalah. Coba lagi nanti.');
      }

      final ada = data.tersedia(now);
      if (data.harga <= 0 || ada <= 0) {
        throw PesananException('${item.nama} sedang tidak tersedia.');
      }
      if (ada < item.jumlah) {
        throw PesananException(
          'Stok ${item.nama} tersisa $ada. Ubah jumlah di keranjang.',
        );
      }
      if (data.harga != item.harga) {
        throw PesananException(
          'Harga ${item.nama} berubah menjadi ${Formatters.rupiah(data.harga)}. '
          'Periksa kembali keranjang.',
        );
      }
    }
  }

  /// Menyimpan pesanan (dan foto resep jika ada) dalam satu batch.
  /// Mengembalikan id pesanan.
  Future<String> buat(Pesanan pesanan, {ResepDraft? resep}) async {
    if (pesanan.adaResep != (resep != null)) {
      throw const PesananException('Data resep tidak sesuai dengan pesanan.');
    }

    final ref = _pesanan.doc();
    final batch = _firestore.batch()
      ..set(ref, {
        ...pesanan.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

    if (resep != null) {
      batch.set(ref.collection('resep').doc('foto'), {
        'foto': Blob(resep.foto),
        'ukuran': resep.foto.length,
        'tipe': 'image/jpeg',
        'aiHasil': resep.ai.hasil.kode,
        'aiCatatan': resep.ai.catatan,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    return ref.id;
  }

  /// Satu pesanan, realtime. `null` jika tidak ada atau dokumennya rusak.
  Stream<Pesanan?> watchOne(String id) {
    return _pesanan.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      try {
        return Pesanan.fromFirestore(doc);
      } on FormatException catch (e) {
        debugPrint('[PesananService] Dilewati (${doc.id}): $e');
        return null;
      }
    });
  }

  /// Pembayaran simulasi. Hanya untuk pesanan Menunggu Pembayaran.
  Future<void> bayar(String id) {
    final ref = _pesanan.doc(id);

    return _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists) {
        throw const PesananException('Pesanan tidak ditemukan.');
      }
      final pesanan = Pesanan.fromFirestore(snapshot);
      if (pesanan.status != StatusPesanan.menungguPembayaran) {
        throw const PesananException(
          'Pesanan ini sudah tidak menunggu pembayaran.',
        );
      }

      final berikutnya = pesanan.statusResep == StatusResep.menunggu
          ? StatusPesanan.menungguVerifikasiResep
          : StatusPesanan.diproses;

      tx.update(ref, {
        'status': berikutnya.kode,
        'sudahBayar': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<List<Pesanan>> watchMilik(String userId) =>
      _watchDaftar(_pesanan.where('userId', isEqualTo: userId));

  /// Query WAJIB memfilter `apotekId` agar sesuai Security Rules.
  Stream<List<Pesanan>> watchApotek(String apotekId) =>
      _watchDaftar(_pesanan.where('apotekId', isEqualTo: apotekId));

  Stream<List<Pesanan>> _watchDaftar(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snapshot) {
      final list = <Pesanan>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Pesanan.fromFirestore(doc));
        } on FormatException catch (e) {
          debugPrint('[PesananService] Dilewati (${doc.id}): $e');
        }
      }
      // Tanpa orderBy supaya tidak butuh index. Waktu null = baru dibuat.
      final sekarang = DateTime.now();
      list.sort(
        (a, b) => (b.dibuat ?? sekarang).compareTo(a.dibuat ?? sekarang),
      );
      return list;
    });
  }

  /// Foto resep. `null` jika pesanan tidak punya resep.
  Future<ResepFoto?> ambilFotoResep(String pesananId) async {
    final doc =
        await _pesanan.doc(pesananId).collection('resep').doc('foto').get();
    final data = doc.data();
    if (data == null) return null;

    final foto = data['foto'];
    if (foto is! Blob) throw const PesananException('Foto resep rusak.');
    return ResepFoto(
      foto: foto.bytes,
      ai: HasilAiResep.dariKode(data['aiHasil'] as String?),
      catatan: (data['aiCatatan'] as String?) ?? '',
    );
  }

  /// Mengubah status dalam transaksi. Gagal jika status saat ini bukan
  /// salah satu dari [dari] (mis. sudah diubah pihak lain).
  Future<void> _transisi(
    String id, {
    required Set<StatusPesanan> dari,
    required Map<String, Object?> Function(Map<String, dynamic> data) ubah,
  }) {
    final ref = _pesanan.doc(id);

    return _firestore.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw const PesananException('Pesanan tidak ditemukan.');
      }
      final status = data['status'];
      if (status is! String || !dari.any((s) => s.kode == status)) {
        throw const PesananException(
          'Status pesanan sudah berubah. Muat ulang halaman ini.',
        );
      }
      tx.update(ref, {
        ...ubah(data),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static const Set<StatusPesanan> _bisaDibatalkan = {
    StatusPesanan.menungguPembayaran,
    StatusPesanan.menungguVerifikasiResep,
    StatusPesanan.diproses,
  };

  /// Pembatalan oleh Pengguna atau penolakan oleh Apoteker.
  /// Tidak bisa dilakukan setelah pesanan dikemas.
  Future<void> batalkan(String id, String alasan) {
    return _transisi(
      id,
      dari: _bisaDibatalkan,
      ubah: (_) => {
        'status': StatusPesanan.dibatalkan.kode,
        'alasanBatal': alasan.trim(),
      },
    );
  }

  Future<void> setujuiResep(String id) {
    return _transisi(
      id,
      dari: {StatusPesanan.menungguVerifikasiResep},
      ubah: (_) => {
        'status': StatusPesanan.diproses.kode,
        'statusResep': StatusResep.disetujui.kode,
      },
    );
  }

  Future<void> tolakResep(String id, String alasan) {
    return _transisi(
      id,
      dari: {StatusPesanan.menungguVerifikasiResep},
      ubah: (_) => {
        'status': StatusPesanan.dibatalkan.kode,
        'statusResep': StatusResep.ditolak.kode,
        'alasanBatal': alasan.trim(),
      },
    );
  }

  /// Dikemas → Dalam Pengiriman, atau Dalam Pengiriman → Selesai.
  /// Pesanan COD otomatis ditandai sudah dibayar saat Selesai.
  Future<void> majukan(String id, StatusPesanan tujuan) {
    final dari = switch (tujuan) {
      StatusPesanan.dalamPengiriman => StatusPesanan.dikemas,
      StatusPesanan.selesai => StatusPesanan.dalamPengiriman,
      _ => throw ArgumentError.value(tujuan, 'tujuan', 'Tidak didukung'),
    };
    return _transisi(
      id,
      dari: {dari},
      ubah: (data) => {
        'status': tujuan.kode,
        if (tujuan == StatusPesanan.selesai &&
            data['metode'] == MetodeBayar.cod.kode)
          'sudahBayar': true,
      },
    );
  }
}