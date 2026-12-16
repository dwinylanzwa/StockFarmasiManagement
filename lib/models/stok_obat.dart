import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../errors/admin_exception.dart';
import 'batch.dart';
import 'transaksi_stok.dart';

abstract final class HargaLimits {
  /// Harus sama dengan batas di `firestore.rules`.
  static const int maks = 100000000;
}

/// Stok satu obat di satu apotek (Firestore: `apotek/{id}/stok/{obatId}`).
///
/// Semua method perubahan **tidak mengubah objek ini**; mereka mengembalikan
/// [StokObat] baru, sehingga aman dipakai ulang di dalam transaksi.
class StokObat extends Equatable {
  const StokObat({
    required this.obatId,
    this.batches = const [],
    this.harga = 0,
  });

  /// Melempar [FormatException] jika dokumen atau salah satu batch rusak.
  factory StokObat.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) throw FormatException('Dokumen stok ${doc.id} kosong');

    final raw = data['batches'];
    if (raw is! Map<String, dynamic>) {
      throw FormatException('Stok ${doc.id} tidak memiliki batches valid');
    }

    final list = <Batch>[];
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic>) {
        throw FormatException('Batch ${entry.key} tidak valid');
      }
      list.add(Batch.fromMap(entry.key, value));
    }

    // Dokumen yang dibuat sebelum fitur harga tidak punya field ini.
    final harga = data['harga'];
    return StokObat(
      obatId: doc.id,
      batches: list,
      harga: harga is int ? harga : 0,
    );
  }

  final String obatId;
  final List<Batch> batches;

  /// Harga jual per unit dalam rupiah. 0 berarti belum ditetapkan.
  final int harga;

  /// Batch urut FEFO: kedaluwarsa paling cepat lebih dulu.
  List<Batch> get fefoBatches {
    final sorted = [...batches];
    sorted.sort((a, b) {
      final byDate = a.kedaluwarsa.compareTo(b.kedaluwarsa);
      return byDate != 0 ? byDate : a.nomorLot.compareTo(b.nomorLot);
    });
    return sorted;
  }

  /// Jumlah fisik di rak, termasuk batch kedaluwarsa.
  int get totalFisik => batches.fold(0, (sum, b) => sum + b.jumlah);

  /// Jumlah yang boleh diberikan: hanya batch yang belum kedaluwarsa.
  int tersedia(DateTime now) => batches
      .where((b) => b.statusAt(now) != BatchStatus.expired)
      .fold(0, (sum, b) => sum + b.jumlah);

  List<Batch> batchExpired(DateTime now) =>
      batches.where((b) => b.statusAt(now) == BatchStatus.expired).toList();

  List<Batch> batchSegera(DateTime now) =>
      batches.where((b) => b.statusAt(now) == BatchStatus.segera).toList();

  StokObat withHarga(int harga) {
    return StokObat(obatId: obatId, batches: batches, harga: harga);
  }

  StokObat withBatch(Batch batch) {
    if (batches.length >= StokConfig.maxBatchPerObat) {
      throw const AdminActionException(
        'Jumlah batch sudah mencapai batas. Hapus batch lama terlebih dahulu.',
      );
    }
    if (batches.any((b) => b.id == batch.id)) {
      throw const AdminActionException('Batch sudah ada. Silakan coba lagi.');
    }
    return StokObat(
      obatId: obatId,
      batches: [...batches, batch],
      harga: harga,
    );
  }

  StokObat withoutBatch(String batchId) {
    if (!batches.any((b) => b.id == batchId)) {
      throw const AdminActionException('Batch tidak ditemukan.');
    }
    return StokObat(
      obatId: obatId,
      batches: batches.where((b) => b.id != batchId).toList(),
      harga: harga,
    );
  }

  /// Mengeluarkan [jumlah] unit dengan aturan FEFO. Batch kedaluwarsa
  /// dilewati. Batch yang habis dihapus dari daftar.
  StokObat issueFefo(int jumlah, DateTime now) =>
      issueFefoDetailed(jumlah, now).stok;

  /// Seperti [issueFefo], tetapi juga mengembalikan rincian batch mana
  /// yang berkurang dan berapa banyak (untuk riwayat transaksi).
  ({StokObat stok, List<BatchMutasi> rincian}) issueFefoDetailed(
    int jumlah,
    DateTime now,
  ) {
    if (jumlah <= 0) {
      throw const AdminActionException('Jumlah harus lebih dari 0.');
    }
    final ada = tersedia(now);
    if (ada < jumlah) {
      throw AdminActionException(
        'Stok tersedia hanya $ada (batch kedaluwarsa tidak dihitung).',
      );
    }

    var sisa = jumlah;
    final next = <Batch>[];
    final rincian = <BatchMutasi>[];
    for (final batch in fefoBatches) {
      if (sisa == 0 || batch.statusAt(now) == BatchStatus.expired) {
        next.add(batch);
        continue;
      }
      final ambil = min(sisa, batch.jumlah);
      sisa -= ambil;
      rincian.add(
        BatchMutasi(
          nomorLot: batch.nomorLot,
          kedaluwarsa: batch.kedaluwarsa,
          jumlah: ambil,
        ),
      );
      final sisaBatch = batch.jumlah - ambil;
      if (sisaBatch > 0) next.add(batch.copyWith(jumlah: sisaBatch));
    }
    return (
      stok: StokObat(obatId: obatId, batches: next, harga: harga),
      rincian: rincian,
    );
  }

  /// Map siap tulis (tanpa `updatedAt`, ditambahkan service).
  Map<String, Object?> toMap() {
    return {
      'obatId': obatId,
      'harga': harga,
      'batches': {for (final b in batches) b.id: b.toMap()},
    };
  }

  @override
  List<Object?> get props => [obatId, batches, harga];
}