import '../errors/admin_exception.dart';
import '../models/app_user.dart';
import '../models/batch.dart';
import '../models/user_role.dart';
import '../utils/validators.dart';
import 'stok_service.dart';

/// Aturan bisnis pengelolaan stok. Hanya Apoteker yang sudah ditugaskan
/// ke sebuah apotek, dan hanya untuk apotek itu.
///
/// Penegak sebenarnya adalah Firestore Rules.
class StokController {
  StokController({
    required this._stokService,
    required this._currentUser,
    DateTime Function()? clock,
  })  : _now = clock ?? DateTime.now;

  final StokService _stokService;
  final AppUser? Function() _currentUser;
  final DateTime Function() _now;

  /// Barang masuk: menambah satu batch.
  Future<void> tambahBatch({
    required String obatId,
    required String nomorLot,
    required DateTime kedaluwarsa,
    required int jumlah,
  }) {
    return _run(() async {
      final apotekId = _requireApotekId();

      final error = Validators.nomorLot(nomorLot) ??
          Validators.jumlahStok(jumlah.toString());
      if (error != null) throw AdminActionException(error);

      final exp = Batch.encodeDate(kedaluwarsa);
      if (exp < Batch.encodeDate(_now())) {
        throw const AdminActionException('Tanggal kedaluwarsa sudah lewat.');
      }

      final batch = Batch(
        id: _stokService.newBatchId(),
        nomorLot: nomorLot.trim(),
        kedaluwarsa: exp,
        jumlah: jumlah,
      );
      await _stokService.mutate(
        apotekId,
        obatId,
        (current) => current.withBatch(batch),
      );
    });
  }

  /// Barang keluar dengan aturan FEFO.
  Future<void> keluarkan({required String obatId, required int jumlah}) {
    return _run(() async {
      final apotekId = _requireApotekId();
      final now = _now();
      await _stokService.mutate(
        apotekId,
        obatId,
        (current) => current.issueFefo(jumlah, now),
      );
    });
  }

  /// Menghapus satu batch (misalnya batch kedaluwarsa yang dimusnahkan).
  Future<void> hapusBatch({required String obatId, required String batchId}) {
    return _run(() async {
      final apotekId = _requireApotekId();
      await _stokService.mutate(
        apotekId,
        obatId,
        (current) => current.withoutBatch(batchId),
      );
    });
  }

  /// Membuat ulang ringkasan ketersediaan apotek ini dari stok yang ada.
  Future<int> sinkronkanKetersediaan() {
    return _run(() async {
      final apotekId = _requireApotekId();
      return _stokService.sinkronkan(apotekId);
    });
  }

  String _requireApotekId() {
    final me = _currentUser();
    if (me == null || me.role != UserRole.apoteker) {
      throw const AdminActionException(
        'Hanya Apoteker yang dapat mengelola stok.',
      );
    }
    final apotekId = me.apotekId;
    if (apotekId == null) {
      throw const AdminActionException(
        'Anda belum ditugaskan ke apotek. Hubungi Superadmin.',
      );
    }
    return apotekId;
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw AdminActionException.from(e);
    }
  }
}