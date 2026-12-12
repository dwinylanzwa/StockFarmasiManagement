import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/errors/admin_exception.dart';
import 'package:halobat/models/app_user.dart';
import 'package:halobat/models/edukasi_draft.dart';
import 'package:halobat/models/edukasi_kategori.dart';
import 'package:halobat/models/user_role.dart';
import 'package:halobat/services/edukasi_controller.dart';
import 'package:halobat/services/edukasi_service.dart';

class _FakeEdukasiService implements EdukasiService {
  final List<String> calls = [];

  @override
  Future<String> create(
    EdukasiDraft draft, {
    required String createdByUid,
    required String penulisNama,
  }) async {
    calls.add('create:${draft.judul.trim()}:$createdByUid:$penulisNama');
    return 'id-baru';
  }

  @override
  Future<void> update(String id, EdukasiDraft draft) async {
    calls.add('update:$id');
  }

  @override
  Future<void> setActive(String id, {required bool isActive}) async {
    calls.add('setActive:$id:$isActive');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AppUser _user(String uid, UserRole role) {
  return AppUser(
    uid: uid,
    nama: 'Nama $uid',
    email: '$uid@halobat.com',
    role: role,
    createdAt: DateTime(2024),
  );
}

EdukasiDraft _draft({
  String judul = 'Judul Artikel',
  String isi = 'Isi artikel yang cukup panjang.',
}) {
  return EdukasiDraft(
    judul: judul,
    kategori: EdukasiKategori.umum,
    isi: isi,
  );
}

void main() {
  late _FakeEdukasiService service;
  late AppUser? current;
  late EdukasiController controller;

  setUp(() {
    service = _FakeEdukasiService();
    current = _user('apt', UserRole.apoteker);
    controller = EdukasiController(
      edukasiService: service,
      currentUser: () => current,
    );
  });

  test('Apoteker dapat membuat, mengubah, dan menonaktifkan artikel', () async {
    final id = await controller.create(_draft(judul: ' Judul Artikel '));
    await controller.update(id, _draft());
    await controller.setActive(id, isActive: false);

    expect(service.calls, [
      'create:Judul Artikel:apt:Nama apt',
      'update:id-baru',
      'setActive:id-baru:false',
    ]);
  });

  test('role selain Apoteker ditolak', () async {
    for (final role in [UserRole.pengguna, UserRole.superadmin]) {
      current = _user('u', role);
      await expectLater(
        controller.create(_draft()),
        throwsA(isA<AdminActionException>()),
      );
      await expectLater(
        controller.setActive('x', isActive: true),
        throwsA(isA<AdminActionException>()),
      );
    }
    expect(service.calls, isEmpty);
  });

  test('input tidak valid ditolak sebelum menulis', () async {
    await expectLater(
      controller.create(_draft(judul: ' ')),
      throwsA(isA<AdminActionException>()),
    );
    await expectLater(
      controller.update('x', _draft(isi: 'pendek')),
      throwsA(isA<AdminActionException>()),
    );
    expect(service.calls, isEmpty);
  });
}