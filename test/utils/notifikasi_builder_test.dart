import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/app_user.dart';
import 'package:halobat/models/konsultasi.dart';
import 'package:halobat/models/konsultasi_status.dart';
import 'package:halobat/models/notifikasi_item.dart';
import 'package:halobat/models/user_role.dart';
import 'package:halobat/utils/notifikasi_builder.dart';

AppUser _user(String uid, UserRole role) => AppUser(
      uid: uid,
      nama: uid,
      email: '$uid@test.com',
      role: role,
      createdAt: DateTime(2026),
    );

Konsultasi _konsul({
  KonsultasiStatus status = KonsultasiStatus.diproses,
  String? apotekerId = 'apt1',
  String lastSenderId = 'u1',
}) {
  final t = DateTime(2026, 12, 15, 10);
  return Konsultasi(
    id: 'k1',
    penggunaId: 'u1',
    penggunaNama: 'Budi',
    apotekerId: apotekerId,
    apotekerNama: apotekerId == null ? null : 'Apt Sari',
    topik: 'Sakit kepala',
    status: status,
    lastSenderId: lastSenderId,
    lastMessage: 'Halo',
    lastMessageAt: t,
    createdAt: t,
    updatedAt: t,
  );
}

Iterable<NotifikasiJenis> _jenis(List<NotifikasiItem> l) => l.map((e) => e.jenis);

void main() {
  final pengguna = _user('u1', UserRole.pengguna);
  final apoteker = _user('apt1', UserRole.apoteker);

  test('pengguna dapat notif pesan baru dari apoteker', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul(lastSenderId: 'apt1')],
      me: pengguna,
    );
    expect(_jenis(hasil), contains(NotifikasiJenis.pesanBaru));
  });

  test('pengguna tidak dapat notif dari pesannya sendiri', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul(lastSenderId: 'u1')],
      me: pengguna,
    );
    expect(_jenis(hasil), isNot(contains(NotifikasiJenis.pesanBaru)));
  });

  test('pengguna dapat notif saat konsultasi diambil', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul()],
      me: pengguna,
    );
    expect(_jenis(hasil), contains(NotifikasiJenis.konsultasiDiambil));
  });

  test('pengguna lain tidak dapat notif konsultasi orang lain', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul(lastSenderId: 'apt1')],
      me: _user('u2', UserRole.pengguna),
    );
    expect(hasil, isEmpty);
  });

  test('apoteker dapat permintaan baru untuk konsultasi menunggu', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul(status: KonsultasiStatus.menunggu, apotekerId: null)],
      me: apoteker,
    );
    expect(_jenis(hasil), [NotifikasiJenis.konsultasiBaru]);
  });

  test('apoteker dapat pesan baru dari pengguna di konsultasinya', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul()],
      me: apoteker,
    );
    expect(_jenis(hasil), [NotifikasiJenis.pesanBaru]);
  });

  test('apoteker lain tidak dapat notif konsultasi yang bukan miliknya', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul()],
      me: _user('apt2', UserRole.apoteker),
    );
    expect(hasil, isEmpty);
  });

  test('konsultasi selesai tidak memunculkan notif pesan', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul(status: KonsultasiStatus.selesai)],
      me: apoteker,
    );
    expect(hasil, isEmpty);
  });

  test('superadmin tidak dapat notif', () {
    final hasil = NotifikasiBuilder.dari(
      konsultasi: [_konsul()],
      me: _user('adm', UserRole.superadmin),
    );
    expect(hasil, isEmpty);
  });
}
