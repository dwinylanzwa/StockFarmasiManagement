import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'obat_golongan.dart';

abstract final class TransaksiLimits {
  static const int alasan = 200;
  static const int alasanMin = 3;
}

/// Jenis transaksi stok. Nilai [value] disimpan di Firestore dan tidak
/// boleh diubah setelah rilis.
enum TransaksiTipe {
  masuk('masuk', 'Barang masuk'),
  keluar('keluar', 'Barang keluar'),
  hapus('hapus', 'Batch dihapus');

  const TransaksiTipe(this.value, this.label);

  final String value;
  final String label;

  /// Melempar [FormatException] jika [value] tidak dikenal (*fail closed*).
  static TransaksiTipe fromValue(String value) {
    for (final tipe in TransaksiTipe.values) {
      if (tipe.value == value) return tipe;
    }
    throw FormatException('Jenis transaksi tidak dikenal: "$value"');
  }
}

/// Perubahan pada satu batch dalam sebuah transaksi.
class BatchMutasi extends Equatable {
  const BatchMutasi({
    required this.nomorLot,
    required this.kedaluwarsa,
    required this.jumlah,
  });

  /// Melempar [FormatException] jika bentuknya rusak.
  factory BatchMutasi.fromMap(Map<String, dynamic> map) {
    final lot = map['lot'];
    final exp = map['exp'];
    final qty = map['qty'];
    if (lot is! String || exp is! int || qty is! int) {
      throw const FormatException('Rincian transaksi tidak valid');
    }
    return BatchMutasi(nomorLot: lot, kedaluwarsa: exp, jumlah: qty);
  }

  final String nomorLot;

  /// Tanggal `yyyymmdd`.
  final int kedaluwarsa;
  final int jumlah;

  DateTime get tanggal => DateTime(
        kedaluwarsa ~/ 10000,
        (kedaluwarsa ~/ 100) % 100,
        kedaluwarsa % 100,
      );

  Map<String, Object?> toMap() {
    return {'lot': nomorLot, 'exp': kedaluwarsa, 'qty': jumlah};
  }

  @override
  List<Object?> get props => [nomorLot, kedaluwarsa, jumlah];
}

/// Satu catatan riwayat stok (Firestore: `apotek/{id}/transaksi/{trxId}`).
class TransaksiStok extends Equatable {
  const TransaksiStok({
    required this.id,
    required this.obatId,
    required this.obatNama,
    required this.golongan,
    required this.tipe,
    required this.jumlah,
    required this.rincian,
    required this.alasan,
    required this.oleh,
    required this.olehNama,
    required this.createdAt,
  });

  /// Melempar [FormatException] jika dokumen rusak.
  factory TransaksiStok.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) throw FormatException('Transaksi ${doc.id} kosong');

    final raw = data['rincian'];
    final jumlah = data['jumlah'];
    if (raw is! List<dynamic> || jumlah is! int) {
      throw FormatException('Transaksi ${doc.id} tidak valid');
    }

    final rincian = <BatchMutasi>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Rincian ${doc.id} tidak valid');
      }
      rincian.add(BatchMutasi.fromMap(item));
    }

    String text(String key) => data[key] as String? ?? '';

    return TransaksiStok(
      id: doc.id,
      obatId: text('obatId'),
      obatNama: text('obatNama'),
      golongan: ObatGolongan.fromValue(text('golongan')),
      tipe: TransaksiTipe.fromValue(text('tipe')),
      jumlah: jumlah,
      rincian: rincian,
      alasan: text('alasan'),
      oleh: text('oleh'),
      olehNama: text('olehNama'),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  final String id;
  final String obatId;
  final String obatNama;
  final ObatGolongan golongan;
  final TransaksiTipe tipe;

  /// Total unit pada transaksi ini.
  final int jumlah;
  final List<BatchMutasi> rincian;
  final String alasan;
  final String oleh;
  final String olehNama;
  final DateTime createdAt;

  /// Aturan alasan. HARUS sama dengan `alasanOk` di `firestore.rules`:
  /// - penghapusan batch: wajib;
  /// - barang keluar: wajib jika obat narkotika/psikotropika;
  /// - barang masuk: opsional.
  ///
  /// `null` jika valid, atau pesan error.
  static String? cekAlasan(
    ObatGolongan golongan,
    TransaksiTipe tipe,
    String alasan,
  ) {
    final text = alasan.trim();
    if (text.length > TransaksiLimits.alasan) {
      return 'Alasan maksimal ${TransaksiLimits.alasan} karakter.';
    }
    final wajib = switch (tipe) {
      TransaksiTipe.masuk => false,
      TransaksiTipe.hapus => true,
      TransaksiTipe.keluar => golongan.isControlled,
    };
    if (wajib && text.length < TransaksiLimits.alasanMin) {
      return 'Alasan wajib diisi (minimal ${TransaksiLimits.alasanMin} '
          'karakter).';
    }
    return null;
  }

  @override
  List<Object?> get props => [
        id,
        obatId,
        obatNama,
        golongan,
        tipe,
        jumlah,
        rincian,
        alasan,
        oleh,
        olehNama,
        createdAt,
      ];
}