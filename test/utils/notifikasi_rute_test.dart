import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/user_role.dart';
import 'package:halobat/navigation/route_paths.dart';
import 'package:halobat/utils/notifikasi_rute.dart';

void main() {
  test('menerima rute di area role sendiri', () {
    expect(
      NotifikasiRute.aman('/apoteker/konsultasi/abc', UserRole.apoteker),
      '/apoteker/konsultasi/abc',
    );
  });

  test('menolak rute di area role lain', () {
    expect(NotifikasiRute.aman('/superadmin/users', UserRole.pengguna), isNull);
    expect(NotifikasiRute.aman('/apoteker/stok', UserRole.superadmin), isNull);
  });

  test('menolak kosong, bukan path internal, dan skema atau host luar', () {
    for (final rute in [
      null,
      '',
      'apoteker/stok',
      'https://evil.com/apoteker',
      '//evil.com/apoteker',
      '/login',
    ]) {
      expect(NotifikasiRute.aman(rute, UserRole.apoteker), isNull, reason: '$rute');
    }
  });

  test('notifikasiFor berada di area milik role-nya', () {
    for (final role in UserRole.values) {
      expect(RoutePaths.ownerOf(RoutePaths.notifikasiFor(role)), role);
    }
  });
}