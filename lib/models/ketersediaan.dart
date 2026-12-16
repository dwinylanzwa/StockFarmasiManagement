import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'batch.dart';
import 'stok_obat.dart';

/// Jumlah unit dengan tanggal kedaluwarsa tertentu (tanpa nomor lot).
class SebaranBatch extends Equatable {
  const SebaranBatch({required this.kedaluwarsa, required this.jumlah});

  /// Tanggal `yyyymmdd`.
  final int kedaluwarsa;
  final int jumlah;

  Map<String, Object?> toMap() => {'exp': kedaluwarsa, 'qty': jumlah};

  @override
  List<Object?> get props => [kedaluwarsa, jumlah];
}

/// Ringkasan ketersediaan satu obat di satu apotek.
///
/// Boleh dibaca semua user aktif (Firestore: `ketersediaan/{apotekId}_{obatId}`).
/// Sengaja TIDAK memuat nomor lot atau detail batch lain.
class Ketersediaan extends Equatable {
  const Ketersediaan({
    required this.apotekId,
    required this.obatId,
    this.sebaran = const [],
    this.harga = 0,
  });

  /// Meringkas [stok] menjadi sebaran per tanggal kedaluwarsa dan harga.
  factory Ketersediaan.fromStok(String apotekId, StokObat stok) {
    final perTanggal = <int, int>{};
    for (final batch in stok.batches) {
      if (batch.jumlah <= 0) continue;
      perTanggal.update(
        batch.kedaluwarsa,
        (value) => value + batch.jumlah,
        ifAbsent: () => batch.jumlah,
      );
    }
    final tanggal = perTanggal.keys.toList()..sort();
    return Ketersediaan(
      apotekId: apotekId,
      obatId: stok.obatId,
      harga: stok.harga,
      sebaran: [
        for (final t in tanggal)
          SebaranBatch(kedaluwarsa: t, jumlah: perTanggal[t]!),
      ],
    );
  }

  /// Melempar [FormatException] jika dokumen rusak.
  factory Ketersediaan.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw FormatException('Dokumen ketersediaan ${doc.id} kosong');
    }
    final apotekId = data['apotekId'];
    final obatId = data['obatId'];
    final raw = data['sebaran'];
    if (apotekId is! String || obatId is! String || raw is! List<dynamic>) {
      throw FormatException('Ketersediaan ${doc.id} tidak valid');
    }

    final list = <SebaranBatch>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Sebaran ${doc.id} tidak valid');
      }
      final exp = item['exp'];
      final qty = item['qty'];
      if (exp is! int || qty is! int) {
        throw FormatException('Sebaran ${doc.id} tidak valid');
      }
      list.add(SebaranBatch(kedaluwarsa: exp, jumlah: qty));
    }

    // Dokumen yang dibuat sebelum fitur harga tidak punya field ini.
    final harga = data['harga'];
    return Ketersediaan(
      apotekId: apotekId,
      obatId: obatId,
      sebaran: list,
      harga: harga is int ? harga : 0,
    );
  }

  final String apotekId;
  final String obatId;
  final List<SebaranBatch> sebaran;

  /// Harga jual per unit (rupiah). 0 berarti belum ditetapkan.
  final int harga;

  /// ID dokumen. Harus sama dengan aturan di `firestore.rules`.
  static String docId(String apotekId, String obatId) => '${apotekId}_$obatId';

  static DateTime decodeDate(int value) =>
      DateTime(value ~/ 10000, (value ~/ 100) % 100, value % 100);

  /// Batas terakhir pemakaian adalah tanggal kedaluwarsa itu sendiri.
  Iterable<SebaranBatch> _belumKedaluwarsa(DateTime now) {
    final today = Batch.encodeDate(now);
    return sebaran.where((s) => s.kedaluwarsa >= today && s.jumlah > 0);
  }

  /// Jumlah yang boleh diberikan (batch kedaluwarsa tidak dihitung).
  int tersedia(DateTime now) =>
      _belumKedaluwarsa(now).fold(0, (sum, s) => sum + s.jumlah);

  /// Tanggal kedaluwarsa paling dekat di antara batch yang masih berlaku.
  DateTime? kedaluwarsaTerdekat(DateTime now) {
    final aktif = _belumKedaluwarsa(now).toList();
    if (aktif.isEmpty) return null;
    final terdekat =
        aktif.map((s) => s.kedaluwarsa).reduce((a, b) => a < b ? a : b);
    return decodeDate(terdekat);
  }

  /// Map siap tulis (tanpa `updatedAt`, ditambahkan service).
  Map<String, Object?> toMap() {
    return {
      'apotekId': apotekId,
      'obatId': obatId,
      'harga': harga,
      'sebaran': sebaran.map((s) => s.toMap()).toList(),
    };
  }

  @override
  List<Object?> get props => [apotekId, obatId, sebaran, harga];
}