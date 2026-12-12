import 'package:equatable/equatable.dart';

/// Konfigurasi stok. Ubah di sini jika kebijakan apotek berbeda.
abstract final class StokConfig {
  /// Batch dianggap "segera kedaluwarsa" jika sisa harinya ≤ nilai ini.
  static const int segeraHari = 90;

  /// Stok tersedia di bawah nilai ini dianggap menipis.
  static const int batasMenipis = 10;

  static const int maxJumlah = 1000000;
  static const int maxBatchPerObat = 200;
}

enum BatchStatus { expired, segera, aman }

/// Satu batch/lot obat di sebuah apotek.
class Batch extends Equatable {
  const Batch({
    required this.id,
    required this.nomorLot,
    required this.kedaluwarsa,
    required this.jumlah,
  });

  /// Membaca satu entri peta `batches`. Melempar [FormatException] jika
  /// bentuknya rusak.
  factory Batch.fromMap(String id, Map<String, dynamic> map) {
    final lot = map['lot'];
    final exp = map['exp'];
    final qty = map['qty'];
    if (lot is! String || exp is! int || qty is! int) {
      throw FormatException('Batch $id tidak valid');
    }
    return Batch(id: id, nomorLot: lot, kedaluwarsa: exp, jumlah: qty);
  }

  final String id;
  final String nomorLot;

  /// Tanggal kedaluwarsa dalam bentuk angka `yyyymmdd`, contoh 20271231.
  final int kedaluwarsa;
  final int jumlah;

  static int encodeDate(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  DateTime get tanggal =>
      DateTime(kedaluwarsa ~/ 10000, (kedaluwarsa ~/ 100) % 100, kedaluwarsa % 100);

  /// Batas terakhir pemakaian adalah tanggal kedaluwarsa itu sendiri.
  BatchStatus statusAt(DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final exp = DateTime.utc(
      kedaluwarsa ~/ 10000,
      (kedaluwarsa ~/ 100) % 100,
      kedaluwarsa % 100,
    );
    if (exp.isBefore(today)) return BatchStatus.expired;
    if (exp.difference(today).inDays <= StokConfig.segeraHari) {
      return BatchStatus.segera;
    }
    return BatchStatus.aman;
  }

  Batch copyWith({int? jumlah}) {
    return Batch(
      id: id,
      nomorLot: nomorLot,
      kedaluwarsa: kedaluwarsa,
      jumlah: jumlah ?? this.jumlah,
    );
  }

  Map<String, Object?> toMap() {
    return {'lot': nomorLot, 'exp': kedaluwarsa, 'qty': jumlah};
  }

  @override
  List<Object?> get props => [id, nomorLot, kedaluwarsa, jumlah];
}