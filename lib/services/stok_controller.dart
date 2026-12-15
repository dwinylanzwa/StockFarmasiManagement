import '../errors/admin_exception.dart';
import '../models/app_user.dart';
import '../models/batch.dart';
import '../models/transaksi_stok.dart';
import '../models/user_role.dart';
import '../utils/validators.dart';
import 'stok_service.dart';

/// Aturan bisnis pengelolaan stok. Hanya Apoteker yang sudah ditugaskan
/// ke sebuah apotek, dan hanya untuk apotek itu.
///
/// Setiap perubahan stok otomatis tercatat di riwayat transaksi.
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

  /// Barang masuk: menambah satu batch. [keterangan] opsional.
  Future<void> tambahBatch({
    required String obatId,
    required String nomorLot,
    required DateTime kedaluwarsa,
    required int jumlah,
    String keterangan = '',
  }) {
    return _run(() async {
      final (:me, :apotekId) = _requireApoteker();

      final error = Validators.nomorLot(nomorLot) ??
          Validators.jumlahStok(jumlah.toString()) ??
          Validators.alasanStok(wajib: false)(keterangan);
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
      final mutasi = BatchMutasi(
        nomorLot: batch.nomorLot,
        kedaluwarsa: exp,
        jumlah: jumlah,
      );

      await _stokService.mutate(
        apotekId,
        obatId,
        oleh: me.uid,
        olehNama: me.nama,
        alasan: keterangan,
        change: (current) => StokChange(
          stok: current.withBatch(batch),
          tipe: TransaksiTipe.masuk,
          rincian: [mutasi],
        ),
      );
    });
  }

  /// Barang keluar dengan aturan FEFO. [alasan] wajib untuk obat
  /// narkotika/psikotropika (diperiksa di service dengan golongan asli).
  Future<void> keluarkan({
    required String obatId,
    required int jumlah,
    String alasan = '',
  }) {
    return _run(() async {
      final (:me, :apotekId) = _requireApoteker();
      final error = Validators.alasanStok(wajib: false)(alasan);
      if (error != null) throw AdminActionException(error);

      final now = _now();
      await _stokService.mutate(
        apotekId,
        obatId,
        oleh: me.uid,
        olehNama: me.nama,
        alasan: alasan,
        change: (current) {
          final hasil = current.issueFefoDetailed(jumlah, now);
          return StokChange(
            stok: hasil.stok,
            tipe: TransaksiTipe.keluar,
            rincian: hasil.rincian,
          );
        },
      );
    });
  }

  /// Menghapus satu batch (misalnya batch kedaluwarsa yang dimusnahkan).
  /// [alasan] selalu wajib.
  Future<void> hapusBatch({
    required String obatId,
    required String batchId,
    required String alasan,
  }) {
    return _run(() async {
      final (:me, :apotekId) = _requireApoteker();
      final error = Validators.alasanStok(wajib: true)(alasan);
      if (error != null) throw AdminActionException(error);

      await _stokService.mutate(
        apotekId,
        obatId,
        oleh: me.uid,
        olehNama: me.nama,
        alasan: alasan,
        change: (current) {
          Batch? target;
          for (final b in current.batches) {
            if (b.id == batchId) target = b;
          }
          if (target == null) {
            throw const AdminActionException('Batch tidak ditemukan.');
          }
          return StokChange(
            stok: current.withoutBatch(batchId),
            tipe: TransaksiTipe.hapus,
            rincian: [
              BatchMutasi(
                nomorLot: target.nomorLot,
                kedaluwarsa: target.kedaluwarsa,
                jumlah: target.jumlah,
              ),
            ],
          );
        },
      );
    });
  }

  /// Mengatur harga jual obat di apotek Apoteker ini.
  Future<void> aturHarga({required String obatId, required int harga}) {
    return _run(() async {
      final apotekId = _requireApoteker().apotekId;
      final error = Validators.hargaObat(harga.toString());
      if (error != null) throw AdminActionException(error);
      await _stokService.aturHarga(apotekId, obatId, harga);
    });
  }

  /// Membuat ulang ringkasan ketersediaan apotek ini dari stok yang ada.
  Future<int> sinkronkanKetersediaan() {
    return _run(() async {
      final (:me, :apotekId) = _requireApoteker();
      assert(me.role == UserRole.apoteker, 'Hanya Apoteker');
      return _stokService.sinkronkan(apotekId);
    });
  }

  ({AppUser me, String apotekId}) _requireApoteker() {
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
    return (me: me, apotekId: apotekId);
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw AdminActionException.from(e);
    }
  }
}