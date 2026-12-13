import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/errors/admin_exception.dart';
import 'package:halobat/models/app_user.dart';
import 'package:halobat/models/user_role.dart';
import 'package:halobat/services/konsultasi_controller.dart';
import 'package:halobat/services/konsultasi_service.dart';

class _FakeKonsultasiService implements KonsultasiService {
  final List<String> calls = [];

  @override
  Future<String> buat({
    required String penggunaId,
    required String penggunaNama,
    required String topik,
    required String pesanAwal,
  }) async {
    calls.add('buat:$penggunaId:$penggunaNama:${topik.trim()}');
    return 'k1';
  }

  @override
  Future<void> kirimPesan({
    required String konsultasiId,
    required String senderId,
    required UserRole senderRole,
    required String teks,
  }) async {
    calls.add('kirim:$konsultasiId:$senderId:${senderRole.value}');
  }

  @override
  Future<void> ambil(
    String id, {
    required String apotekerId,
    required String apotekerNama,
  }) async {
    calls.add('ambil:$id:$apotekerId:$apotekerNama');
  }

  @override
  Future<void> selesaikan(String id) async {
    calls.add('selesaikan:$id');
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

void main() {
  late _FakeKonsultasiService service;
  late AppUser? current;
  late KonsultasiController controller;

  setUp(() {
    service = _FakeKonsultasiService();
    current = _user('u1', UserRole.pengguna);
    controller = KonsultasiController(
      konsultasiService: service,
      currentUser: () => current,
    );
  });

  test('Pengguna dapat memulai konsultasi', () async {
    final id = await controller.mulai(
      topik: ' Efek samping ',
      pesanAwal: 'Apakah aman diminum bersama makanan?',
    );
    expect(id, 'k1');
    expect(service.calls, ['buat:u1:Nama u1:Efek samping']);
  });

  test('hanya Pengguna yang dapat memulai', () async {
    for (final role in [UserRole.apoteker, UserRole.superadmin]) {
      current = _user('x', role);
      await expectLater(
        controller.mulai(topik: 'Topik', pesanAwal: 'Pesan'),
        throwsA(isA<AdminActionException>()),
      );
    }
    current = null;
    await expectLater(
      controller.mulai(topik: 'Topik', pesanAwal: 'Pesan'),
      throwsA(isA<AdminActionException>()),
    );
    expect(service.calls, isEmpty);
  });

  test('topik dan pesan tidak valid ditolak sebelum menulis', () async {
    await expectLater(
      controller.mulai(topik: ' ', pesanAwal: 'Pesan'),
      throwsA(isA<AdminActionException>()),
    );
    await expectLater(
      controller.mulai(topik: 'Topik', pesanAwal: '   '),
      throwsA(isA<AdminActionException>()),
    );
    await expectLater(
      controller.kirim('k1', 'a' * 2001),
      throwsA(isA<AdminActionException>()),
    );
    expect(service.calls, isEmpty);
  });

  test('Pengguna dan Apoteker dapat mengirim pesan, Superadmin tidak', () async {
    await controller.kirim('k1', 'Halo');
    current = _user('apt', UserRole.apoteker);
    await controller.kirim('k1', 'Halo juga');
    expect(service.calls, ['kirim:k1:u1:pengguna', 'kirim:k1:apt:apoteker']);

    current = _user('adm', UserRole.superadmin);
    await expectLater(
      controller.kirim('k1', 'Intip'),
      throwsA(isA<AdminActionException>()),
    );
  });

  test('hanya Apoteker yang dapat mengambil konsultasi', () async {
    await expectLater(
      controller.ambil('k1'),
      throwsA(isA<AdminActionException>()),
    );
    current = _user('apt', UserRole.apoteker);
    await controller.ambil('k1');
    expect(service.calls, ['ambil:k1:apt:Nama apt']);
  });

  test('Superadmin tidak dapat menyelesaikan konsultasi', () async {
    current = _user('adm', UserRole.superadmin);
    await expectLater(
      controller.selesaikan('k1'),
      throwsA(isA<AdminActionException>()),
    );
    current = _user('u1', UserRole.pengguna);
    await controller.selesaikan('k1');
    expect(service.calls, ['selesaikan:k1']);
  });
}