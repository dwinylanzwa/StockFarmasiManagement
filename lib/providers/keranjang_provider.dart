import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/keranjang.dart';
import '../services/keranjang_prefs.dart';
import 'current_user_provider.dart';

/// Hasil menambahkan obat ke keranjang.
enum TambahHasil {
  berhasil,

  /// Jumlah dipotong agar tidak melebihi stok atau batas per item.
  dibatasi,

  /// Keranjang berisi obat dari apotek lain.
  apotekBerbeda,

  /// Stok habis atau harga belum ditetapkan.
  tidakTersedia,

  /// Jumlah jenis obat di keranjang sudah mencapai batas.
  penuh,
}

class KeranjangNotifier extends Notifier<Keranjang> {
  final KeranjangPrefs _prefs = KeranjangPrefs();
  String? _uid;

  @override
  Keranjang build() {
    // Berganti user atau logout membangun ulang state menjadi kosong.
    final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
    _uid = uid;
    if (uid != null) Future<void>.microtask(() => _muat(uid));
    return const Keranjang();
  }

  Future<void> _muat(String uid) async {
    try {
      final tersimpan = await _prefs.muat(uid);
      if (_uid == uid && state.kosong) state = tersimpan;
    } catch (_) {
      // Tanpa penyimpanan lokal, keranjang hanya hidup selama sesi.
    }
  }

  void _set(Keranjang keranjang) {
    state = keranjang;
    final uid = _uid;
    if (uid != null) unawaited(_prefs.simpan(uid, keranjang));
  }

  /// Menambahkan [jumlah] unit. [stokTersedia] dan [harga] berasal dari
  /// ketersediaan apotek saat ini.
  TambahHasil tambah({
    required String apotekId,
    required String apotekNama,
    required String obatId,
    required String nama,
    required int harga,
    required bool wajibResep,
    required int jumlah,
    required int stokTersedia,
  }) {
    if (stokTersedia <= 0 || harga <= 0) return TambahHasil.tidakTersedia;
    if (!state.kosong && state.apotekId != apotekId) {
      return TambahHasil.apotekBerbeda;
    }

    final sudah = state.jumlahDi(obatId);
    if (sudah == 0 && state.items.length >= KeranjangLimits.maksItem) {
      return TambahHasil.penuh;
    }

    final batas = stokTersedia < KeranjangLimits.maksPerItem
        ? stokTersedia
        : KeranjangLimits.maksPerItem;
    final diminta = sudah + jumlah;
    final target = diminta < batas ? diminta : batas;
    if (target <= sudah) return TambahHasil.dibatasi;

    _set(
      state.dengan(
        apotekId: apotekId,
        apotekNama: apotekNama,
        item: KeranjangItem(
          obatId: obatId,
          nama: nama,
          harga: harga,
          jumlah: target,
          wajibResep: wajibResep,
        ),
      ),
    );
    return diminta > batas ? TambahHasil.dibatasi : TambahHasil.berhasil;
  }

  void ubahJumlah(String obatId, int jumlah) {
    final aman = jumlah > KeranjangLimits.maksPerItem
        ? KeranjangLimits.maksPerItem
        : jumlah;
    _set(state.ubahJumlah(obatId, aman));
  }

  void hapus(String obatId) => _set(state.hapus(obatId));

  void perbaruiHarga(String obatId, int harga) {
    if (harga <= 0) return;
    _set(state.perbaruiHarga(obatId, harga));
  }

  void kosongkan() => _set(const Keranjang());
}

final keranjangProvider = NotifierProvider<KeranjangNotifier, Keranjang>(
  KeranjangNotifier.new,
);