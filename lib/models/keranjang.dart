import 'package:equatable/equatable.dart';

abstract final class KeranjangLimits {
  static const int maksPerItem = 99;
  static const int maksItem = 30;
}

/// Satu baris di keranjang. [harga] adalah salinan saat ditambahkan dan
/// diperbarui otomatis jika harga di apotek berubah.
class KeranjangItem extends Equatable {
  const KeranjangItem({
    required this.obatId,
    required this.nama,
    required this.harga,
    required this.jumlah,
    required this.wajibResep,
  });

  /// Melempar [FormatException] jika bentuknya rusak.
  factory KeranjangItem.fromJson(Map<String, dynamic> json) {
    final obatId = json['obatId'];
    final nama = json['nama'];
    final harga = json['harga'];
    final jumlah = json['jumlah'];
    final wajibResep = json['wajibResep'];
    if (obatId is! String ||
        nama is! String ||
        harga is! int ||
        jumlah is! int ||
        wajibResep is! bool ||
        harga <= 0 ||
        jumlah < 1 ||
        jumlah > KeranjangLimits.maksPerItem) {
      throw const FormatException('Item keranjang tidak valid');
    }
    return KeranjangItem(
      obatId: obatId,
      nama: nama,
      harga: harga,
      jumlah: jumlah,
      wajibResep: wajibResep,
    );
  }

  final String obatId;
  final String nama;
  final int harga;
  final int jumlah;
  final bool wajibResep;

  int get subtotal => harga * jumlah;

  KeranjangItem copyWith({int? harga, int? jumlah}) {
    return KeranjangItem(
      obatId: obatId,
      nama: nama,
      harga: harga ?? this.harga,
      jumlah: jumlah ?? this.jumlah,
      wajibResep: wajibResep,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'obatId': obatId,
      'nama': nama,
      'harga': harga,
      'jumlah': jumlah,
      'wajibResep': wajibResep,
    };
  }

  @override
  List<Object?> get props => [obatId, nama, harga, jumlah, wajibResep];
}

/// Keranjang belanja. Hanya boleh berisi obat dari SATU apotek.
/// Immutable: setiap perubahan mengembalikan objek baru.
class Keranjang extends Equatable {
  const Keranjang({
    this.apotekId,
    this.apotekNama = '',
    this.items = const [],
  });

  /// Melempar [FormatException] jika bentuknya rusak.
  factory Keranjang.fromJson(Map<String, dynamic> json) {
    final apotekId = json['apotekId'];
    final apotekNama = json['apotekNama'];
    final raw = json['items'];
    if (apotekId is! String || apotekNama is! String || raw is! List<dynamic>) {
      throw const FormatException('Keranjang tidak valid');
    }

    final items = <KeranjangItem>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Keranjang tidak valid');
      }
      items.add(KeranjangItem.fromJson(entry));
    }
    if (items.length > KeranjangLimits.maksItem ||
        (items.isNotEmpty && apotekId.isEmpty)) {
      throw const FormatException('Keranjang tidak valid');
    }

    return Keranjang(
      apotekId: items.isEmpty ? null : apotekId,
      apotekNama: apotekNama,
      items: items,
    );
  }

  final String? apotekId;
  final String apotekNama;
  final List<KeranjangItem> items;

  bool get kosong => items.isEmpty;
  int get totalJumlah => items.fold(0, (sum, i) => sum + i.jumlah);
  int get subtotal => items.fold(0, (sum, i) => sum + i.subtotal);
  bool get adaWajibResep => items.any((i) => i.wajibResep);

  int jumlahDi(String obatId) {
    for (final item in items) {
      if (item.obatId == obatId) return item.jumlah;
    }
    return 0;
  }

  /// Menambah item baru atau mengganti item yang sudah ada (jumlah
  /// absolut, bukan penambahan).
  Keranjang dengan({
    required String apotekId,
    required String apotekNama,
    required KeranjangItem item,
  }) {
    final index = items.indexWhere((i) => i.obatId == item.obatId);
    final next = [...items];
    if (index >= 0) {
      next[index] = item;
    } else {
      next.add(item);
    }
    return Keranjang(apotekId: apotekId, apotekNama: apotekNama, items: next);
  }

  /// [jumlah] ≤ 0 menghapus item.
  Keranjang ubahJumlah(String obatId, int jumlah) {
    if (jumlah <= 0) return hapus(obatId);
    return Keranjang(
      apotekId: apotekId,
      apotekNama: apotekNama,
      items: [
        for (final i in items)
          if (i.obatId == obatId) i.copyWith(jumlah: jumlah) else i,
      ],
    );
  }

  Keranjang hapus(String obatId) {
    final sisa = items.where((i) => i.obatId != obatId).toList();
    if (sisa.isEmpty) return const Keranjang();
    return Keranjang(apotekId: apotekId, apotekNama: apotekNama, items: sisa);
  }

  Keranjang perbaruiHarga(String obatId, int harga) {
    return Keranjang(
      apotekId: apotekId,
      apotekNama: apotekNama,
      items: [
        for (final i in items)
          if (i.obatId == obatId) i.copyWith(harga: harga) else i,
      ],
    );
  }

  Map<String, Object?> toJson() {
    return {
      'apotekId': apotekId ?? '',
      'apotekNama': apotekNama,
      'items': items.map((i) => i.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [apotekId, apotekNama, items];
}