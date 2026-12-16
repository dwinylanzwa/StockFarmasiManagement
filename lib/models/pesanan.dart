import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'keranjang.dart';
import 'resep.dart';

abstract final class OngkirConfig {
  static const int tarifFlat = 10000;
  static const int gratisMulai = 150000;

  /// Harus sama dengan batas di `firestore.rules`.
  static const int maks = 50000;

  static int hitung(int subtotal) => subtotal >= gratisMulai ? 0 : tarifFlat;
}

enum MetodeBayar {
  transferBank(
    'transferBank',
    'Transfer bank',
    'Virtual account (simulasi)',
  ),
  eWallet('eWallet', 'E-wallet', 'GoPay, OVO, DANA (simulasi)'),
  qris('qris', 'QRIS', 'Pindai kode QR (simulasi)'),
  cod('cod', 'Bayar di tempat (COD)', 'Bayar tunai saat obat diterima');

  const MetodeBayar(this.kode, this.label, this.deskripsi);

  final String kode;
  final String label;
  final String deskripsi;

  bool get bayarDimuka => this != cod;

  static MetodeBayar dariKode(String kode) {
    for (final m in values) {
      if (m.kode == kode) return m;
    }
    throw FormatException('Metode bayar tidak dikenal: $kode');
  }
}

enum StatusPesanan {
  menungguPembayaran('menungguPembayaran', 'Menunggu Pembayaran'),
  menungguVerifikasiResep(
    'menungguVerifikasiResep',
    'Menunggu Verifikasi Resep',
  ),
  diproses('diproses', 'Diproses'),
  dikemas('dikemas', 'Dikemas'),
  dalamPengiriman('dalamPengiriman', 'Dalam Pengiriman'),
  selesai('selesai', 'Selesai'),
  dibatalkan('dibatalkan', 'Dibatalkan');

  const StatusPesanan(this.kode, this.label);

  final String kode;
  final String label;

  /// Status saat pesanan dibuat. Harus sama dengan `statusAwalValid` di
  /// `firestore.rules`.
  static StatusPesanan awal({
    required MetodeBayar metode,
    required bool adaResep,
  }) {
    if (metode.bayarDimuka) return menungguPembayaran;
    return adaResep ? menungguVerifikasiResep : diproses;
  }

  static StatusPesanan dariKode(String kode) {
    for (final s in values) {
      if (s.kode == kode) return s;
    }
    throw FormatException('Status pesanan tidak dikenal: $kode');
  }
}

enum StatusResep {
  tidakPerlu('tidakPerlu'),
  menunggu('menunggu'),
  disetujui('disetujui'),
  ditolak('ditolak');

  const StatusResep(this.kode);

  final String kode;

  static StatusResep dariKode(String kode) {
    for (final s in values) {
      if (s.kode == kode) return s;
    }
    throw FormatException('Status resep tidak dikenal: $kode');
  }
}

/// Salinan item keranjang saat pesanan dibuat. Tidak berubah lagi.
class PesananItem extends Equatable {
  const PesananItem({
    required this.obatId,
    required this.nama,
    required this.harga,
    required this.jumlah,
    required this.wajibResep,
  });

  factory PesananItem.dariKeranjang(KeranjangItem item) {
    return PesananItem(
      obatId: item.obatId,
      nama: item.nama,
      harga: item.harga,
      jumlah: item.jumlah,
      wajibResep: item.wajibResep,
    );
  }

  /// Melempar [FormatException] jika bentuknya rusak.
  factory PesananItem.fromMap(Map<String, dynamic> map) {
    final obatId = map['obatId'];
    final nama = map['nama'];
    final harga = map['harga'];
    final jumlah = map['jumlah'];
    final wajibResep = map['wajibResep'];
    if (obatId is! String ||
        nama is! String ||
        harga is! int ||
        jumlah is! int ||
        wajibResep is! bool) {
      throw const FormatException('Item pesanan tidak valid');
    }
    return PesananItem(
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

  Map<String, Object?> toMap() {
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

class Pesanan extends Equatable {
  const Pesanan({
    required this.id,
    required this.userId,
    required this.apotekId,
    required this.apotekNama,
    required this.penerima,
    required this.telepon,
    required this.alamat,
    required this.catatan,
    required this.items,
    required this.subtotal,
    required this.ongkir,
    required this.total,
    required this.metode,
    required this.status,
    required this.statusResep,
    required this.resepAi,
    required this.sudahBayar,
    required this.alasanBatal,
    this.dibuat,
    this.updatedAt,
  });

  /// Pesanan baru dari keranjang. [id] kosong sampai disimpan.
  factory Pesanan.baru({
    required String userId,
    required Keranjang keranjang,
    required String penerima,
    required String telepon,
    required String alamat,
    required String catatan,
    required MetodeBayar metode,
    ResepAiHasil? ai,
  }) {
    final adaResep = keranjang.adaWajibResep;
    final subtotal = keranjang.subtotal;
    final ongkir = OngkirConfig.hitung(subtotal);
    return Pesanan(
      id: '',
      userId: userId,
      apotekId: keranjang.apotekId ?? '',
      apotekNama: keranjang.apotekNama,
      penerima: penerima.trim(),
      telepon: telepon.trim(),
      alamat: alamat.trim(),
      catatan: catatan.trim(),
      items: keranjang.items.map(PesananItem.dariKeranjang).toList(),
      subtotal: subtotal,
      ongkir: ongkir,
      total: subtotal + ongkir,
      metode: metode,
      status: StatusPesanan.awal(metode: metode, adaResep: adaResep),
      statusResep: adaResep ? StatusResep.menunggu : StatusResep.tidakPerlu,
      resepAi: adaResep ? ai?.hasil : null,
      sudahBayar: false,
      alasanBatal: '',
    );
  }

  /// Melempar [FormatException] jika dokumen rusak.
  factory Pesanan.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) throw FormatException('Pesanan ${doc.id} kosong');

    String teks(String kunci) {
      final v = d[kunci];
      if (v is! String) {
        throw FormatException('Pesanan ${doc.id}: $kunci tidak valid');
      }
      return v;
    }

    int angka(String kunci) {
      final v = d[kunci];
      if (v is! int) {
        throw FormatException('Pesanan ${doc.id}: $kunci tidak valid');
      }
      return v;
    }

    final rawItems = d['items'];
    final bayar = d['sudahBayar'];
    if (rawItems is! List<dynamic> || bayar is! bool) {
      throw FormatException('Pesanan ${doc.id} tidak valid');
    }
    final items = <PesananItem>[];
    for (final e in rawItems) {
      if (e is! Map<String, dynamic>) {
        throw FormatException('Item pesanan ${doc.id} tidak valid');
      }
      items.add(PesananItem.fromMap(e));
    }

    final dibuat = d['createdAt'];
    final diperbarui = d['updatedAt'];
    return Pesanan(
      id: doc.id,
      userId: teks('userId'),
      apotekId: teks('apotekId'),
      apotekNama: teks('apotekNama'),
      penerima: teks('penerima'),
      telepon: teks('telepon'),
      alamat: teks('alamat'),
      catatan: teks('catatan'),
      items: items,
      subtotal: angka('subtotal'),
      ongkir: angka('ongkir'),
      total: angka('total'),
      metode: MetodeBayar.dariKode(teks('metode')),
      status: StatusPesanan.dariKode(teks('status')),
      statusResep: StatusResep.dariKode(teks('statusResep')),
      resepAi: HasilAiResep.dariKode(teks('resepAi')),
      sudahBayar: bayar,
      alasanBatal: teks('alasanBatal'),
      // Null sesaat setelah ditulis, sebelum server mengisi waktu.
      dibuat: dibuat is Timestamp ? dibuat.toDate() : null,
      updatedAt: diperbarui is Timestamp ? diperbarui.toDate() : null,
    );
  }

  final String id;
  final String userId;
  final String apotekId;
  final String apotekNama;
  final String penerima;
  final String telepon;
  final String alamat;
  final String catatan;
  final List<PesananItem> items;
  final int subtotal;
  final int ongkir;
  final int total;
  final MetodeBayar metode;
  final StatusPesanan status;
  final StatusResep statusResep;

  /// Hasil AI saat pesanan dibuat. `null` jika tidak ada resep.
  final HasilAiResep? resepAi;
  final bool sudahBayar;
  final String alasanBatal;
  final DateTime? dibuat;
  final DateTime? updatedAt;

  bool get adaResep => statusResep != StatusResep.tidakPerlu;

  /// Map siap tulis (tanpa `createdAt` dan `updatedAt`, ditambahkan service).
  /// Daftar kuncinya harus sama dengan `validPesananBaru` di `firestore.rules`.
  Map<String, Object?> toMap() {
    return {
      'userId': userId,
      'apotekId': apotekId,
      'apotekNama': apotekNama,
      'penerima': penerima,
      'telepon': telepon,
      'alamat': alamat,
      'catatan': catatan,
      'items': items.map((i) => i.toMap()).toList(),
      'subtotal': subtotal,
      'ongkir': ongkir,
      'total': total,
      'metode': metode.kode,
      'status': status.kode,
      'statusResep': statusResep.kode,
      'resepAi': resepAi?.kode ?? '',
      'sudahBayar': sudahBayar,
      'alasanBatal': alasanBatal,
    };
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        apotekId,
        items,
        total,
        metode,
        status,
        statusResep,
        resepAi,
        sudahBayar,
        alasanBatal,
        updatedAt,
      ];
}