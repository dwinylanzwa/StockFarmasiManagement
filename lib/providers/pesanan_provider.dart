import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/pesanan_exception.dart';
import '../models/pesanan.dart';
import '../services/pesanan_service.dart';
import '../services/resep_ai_service.dart';
import '../services/resep_foto_service.dart';
import '../utils/validators.dart';
import 'current_user_provider.dart';
import 'keranjang_provider.dart';
import 'resep_draft_provider.dart';

final pesananServiceProvider = Provider<PesananService>(
  (ref) => PesananService(FirebaseFirestore.instance),
);

/// Ganti dengan implementasi sungguhan nanti, tanpa mengubah layar.
final resepAiServiceProvider = Provider<ResepAiService>(
  (ref) => const MockResepAiService(),
);

final resepFotoServiceProvider = Provider<ResepFotoService>(
  (ref) => ResepFotoService(),
);

final pesananDetailProvider =
    StreamProvider.autoDispose.family<Pesanan?, String>((ref, id) {
  return ref.watch(pesananServiceProvider).watchOne(id);
});

final pesananControllerProvider = Provider<PesananController>(
  PesananController.new,
);

class PesananController {
  PesananController(this._ref);

  final Ref _ref;

  /// Membuat pesanan dari keranjang. Mengembalikan id pesanan.
  /// Keranjang dan draft resep baru dibersihkan lewat [bersihkan], agar
  /// layar checkout tidak sempat menampilkan "keranjang kosong".
  Future<String> buat({
    required String penerima,
    required String telepon,
    required String alamat,
    required String catatan,
    required MetodeBayar metode,
  }) async {
    final uid = _ref.read(currentUserProvider)?.uid;
    if (uid == null) {
      throw const PesananException('Sesi berakhir. Silakan masuk lagi.');
    }

    final keranjang = _ref.read(keranjangProvider);
    if (keranjang.kosong || keranjang.apotekId == null) {
      throw const PesananException('Keranjang masih kosong.');
    }

    final draft = _ref.read(resepDraftProvider);
    final perluResep = keranjang.adaWajibResep;
    if (perluResep && (draft == null || !draft.bolehLanjut)) {
      throw const PesananException(
        'Unggah foto resep yang terbaca terlebih dahulu.',
      );
    }

    final service = _ref.read(pesananServiceProvider);
    await service.pastikanTersedia(
      keranjang.apotekId!,
      keranjang.items,
      DateTime.now(),
    );

    final pesanan = Pesanan.baru(
      userId: uid,
      keranjang: keranjang,
      penerima: penerima,
      telepon: telepon,
      alamat: alamat,
      catatan: catatan,
      metode: metode,
      ai: perluResep ? draft!.ai : null,
    );
    return service.buat(pesanan, resep: perluResep ? draft : null);
  }

  void bersihkan() {
    _ref.read(keranjangProvider.notifier).kosongkan();
    _ref.read(resepDraftProvider.notifier).hapus();
  }

  Future<void> bayar(String pesananId) {
    return _ref.read(pesananServiceProvider).bayar(pesananId);
  }

  /// Pembatalan oleh Pengguna. [alasan] wajib.
  Future<void> batalkan(String pesananId, String alasan) {
    final error = Validators.alasanPesanan(alasan);
    if (error != null) throw PesananException(error);
    return _ref.read(pesananServiceProvider).batalkan(pesananId, alasan);
  }
}