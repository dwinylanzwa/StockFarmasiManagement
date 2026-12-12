import '../errors/admin_exception.dart';
import '../models/app_user.dart';
import '../models/edukasi_draft.dart';
import '../models/user_role.dart';
import '../utils/validators.dart';
import 'edukasi_service.dart';

/// Aturan bisnis pengelolaan artikel edukasi. Hanya Apoteker yang boleh
/// menulis. Penegak sebenarnya adalah Firestore Rules.
class EdukasiController {
  EdukasiController({
    required EdukasiService edukasiService,
    required this._currentUser,
  })  : _service = edukasiService;

  final EdukasiService _service;
  final AppUser? Function() _currentUser;

  Future<String> create(EdukasiDraft draft) {
    return _run(() async {
      final me = _requireApoteker();
      _validate(draft);
      return _service.create(
        draft,
        createdByUid: me.uid,
        penulisNama: me.nama,
      );
    });
  }

  Future<void> update(String id, EdukasiDraft draft) {
    return _run(() async {
      _requireApoteker();
      _validate(draft);
      await _service.update(id, draft);
    });
  }

  Future<void> setActive(String id, {required bool isActive}) {
    return _run(() async {
      _requireApoteker();
      await _service.setActive(id, isActive: isActive);
    });
  }

  AppUser _requireApoteker() {
    final me = _currentUser();
    if (me == null || me.role != UserRole.apoteker) {
      throw const AdminActionException(
        'Hanya Apoteker yang dapat mengelola artikel edukasi.',
      );
    }
    return me;
  }

  void _validate(EdukasiDraft draft) {
    final error = Validators.judulEdukasi(draft.judul) ??
        Validators.isiEdukasi(draft.isi);
    if (error != null) throw AdminActionException(error);
    if (draft.ringkasan.trim().length > EdukasiLimits.ringkasan) {
      throw const AdminActionException(
        'Ringkasan maksimal ${EdukasiLimits.ringkasan} karakter.',
      );
    }
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw AdminActionException.from(e);
    }
  }
}