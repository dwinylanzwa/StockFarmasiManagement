import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../errors/pesanan_exception.dart';
import '../models/app_user.dart';
import '../models/pesanan.dart';
import '../models/resep_foto.dart';
import '../models/user_role.dart';
import '../services/stok_service.dart';
import 'current_user_provider.dart';
import 'pesanan_provider.dart';
import '../services/pesanan_service.dart';
typedef PesananServiceRef = PesananService;

/// Pesanan milik Pengguna yang sedang login (realtime).
final myPesananProvider = StreamProvider.autoDispose<List<Pesanan>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(const <Pesanan>[]);
  return ref.watch(pesananServiceProvider).watchMilik(uid);
});

/// Pesanan masuk di apotek tempat Apoteker bertugas (realtime).
final pesananApotekProvider = StreamProvider.autoDispose<List<Pesanan>>((ref) {
  final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
  if (apotekId == null) return Stream.value(const <Pesanan>[]);
  return ref.watch(pesananServiceProvider).watchApotek(apotekId);
});

/// Jumlah pesanan yang menunggu tindakan Apoteker.
final jumlahPerluTindakanProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(pesananApotekProvider).valueOrNull ?? const [];
  return list
      .where(
        (p) =>
            p.status == StatusPesanan.menungguVerifikasiResep ||
            p.status == StatusPesanan.diproses,
      )
      .length;
});

/// Foto resep satu pesanan (dibaca sekali saat dibuka).
final fotoResepProvider =
    FutureProvider.autoDispose.family<ResepFoto?, String>((ref, id) {
  return ref.watch(pesananServiceProvider).ambilFotoResep(id);
});

final pesananApotekerControllerProvider = Provider<PesananApotekerController>(
  PesananApotekerController.new,
);

/// Aksi Apoteker pada pesanan. Hanya untuk pesanan apoteknya sendiri.
/// Penegak sebenarnya adalah Firestore Rules.
class PesananApotekerController {
  PesananApotekerController(this._ref);

  final Ref _ref;

  AppUser _apoteker(Pesanan p) {
    final me = _ref.read(currentUserProvider);
    if (me == null || me.role != UserRole.apoteker) {
      throw const PesananException('Hanya Apoteker yang dapat mengelola pesanan.');
    }
    if (me.apotekId == null || me.apotekId != p.apotekId) {
      throw const PesananException('Pesanan ini bukan milik apotek Anda.');
    }
    return me;
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } on PesananException {
      rethrow;
    } on AdminActionException catch (e) {
      throw PesananException(e.message);
    } on FirebaseException catch (e) {
      throw PesananException(AdminActionException.from(e).message);
    }
  }

  PesananServiceRef get _service => _ref.read(pesananServiceProvider);
  

  Future<void> setujuiResep(Pesanan p) => _jalankan(() {
        _apoteker(p);
        return _service.setujuiResep(p.id);
      });

  Future<void> tolakResep(Pesanan p, String alasan) => _jalankan(() {
        _apoteker(p);
        return _service.tolakResep(p.id, alasan);
      });

  /// Menolak atau membatalkan pesanan (sebelum dikemas).
  Future<void> tolakPesanan(Pesanan p, String alasan) => _jalankan(() {
        _apoteker(p);
        return _service.batalkan(p.id, alasan);
      });

  /// Mengemas pesanan dan mengurangi stok (FEFO).
  Future<void> kemas(Pesanan p) => _jalankan(() {
        final me = _apoteker(p);
        return _ref.read(stokServiceProvider).kemasPesanan(
              pesananId: p.id,
              oleh: me.uid,
              olehNama: me.nama,
              now: DateTime.now(),
            );
      });

  Future<void> kirim(Pesanan p) => _jalankan(() {
        _apoteker(p);
        return _service.majukan(p.id, StatusPesanan.dalamPengiriman);
      });

  Future<void> selesaikan(Pesanan p) => _jalankan(() {
        _apoteker(p);
        return _service.majukan(p.id, StatusPesanan.selesai);
      });
}