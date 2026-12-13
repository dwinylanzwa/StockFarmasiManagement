import '../errors/admin_exception.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
import '../utils/validators.dart';
import 'konsultasi_service.dart';

/// Aturan bisnis konsultasi. Penegak sebenarnya adalah Firestore Rules.
///
/// - Memulai: hanya Pengguna.
/// - Mengambil: hanya Apoteker.
/// - Mengirim pesan dan menyelesaikan: Pengguna atau Apoteker.
/// - Superadmin tidak terlibat dalam konsultasi.
class KonsultasiController {
  KonsultasiController({
    required KonsultasiService konsultasiService,
    required AppUser? Function() currentUser,
  })  : _service = konsultasiService,
        _currentUser = currentUser;

  final KonsultasiService _service;
  final AppUser? Function() _currentUser;

  Future<String> mulai({required String topik, required String pesanAwal}) {
    return _run(() async {
      final me = _require(
        {UserRole.pengguna},
        'Hanya Pengguna yang dapat memulai konsultasi.',
      );
      final error = Validators.topikKonsultasi(topik) ??
          Validators.pesanKonsultasi(pesanAwal);
      if (error != null) throw AdminActionException(error);

      return _service.buat(
        penggunaId: me.uid,
        penggunaNama: me.nama,
        topik: topik,
        pesanAwal: pesanAwal,
      );
    });
  }

  Future<void> kirim(String konsultasiId, String teks) {
    return _run(() async {
      final me = _require(
        {UserRole.pengguna, UserRole.apoteker},
        'Anda tidak dapat mengirim pesan di konsultasi ini.',
      );
      final error = Validators.pesanKonsultasi(teks);
      if (error != null) throw AdminActionException(error);

      await _service.kirimPesan(
        konsultasiId: konsultasiId,
        senderId: me.uid,
        senderRole: me.role,
        teks: teks,
      );
    });
  }

  Future<void> ambil(String konsultasiId) {
    return _run(() async {
      final me = _require(
        {UserRole.apoteker},
        'Hanya Apoteker yang dapat mengambil konsultasi.',
      );
      await _service.ambil(
        konsultasiId,
        apotekerId: me.uid,
        apotekerNama: me.nama,
      );
    });
  }

  Future<void> selesaikan(String konsultasiId) {
    return _run(() async {
      _require(
        {UserRole.pengguna, UserRole.apoteker},
        'Anda tidak dapat menyelesaikan konsultasi ini.',
      );
      await _service.selesaikan(konsultasiId);
    });
  }

  AppUser _require(Set<UserRole> allowed, String message) {
    final me = _currentUser();
    if (me == null || !allowed.contains(me.role)) {
      throw AdminActionException(message);
    }
    return me;
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw AdminActionException.from(e);
    }
  }
}