import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/services/notifikasi_baca_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NotifikasiBacaPrefs prefs;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    prefs = NotifikasiBacaPrefs();
  });

  test('kosong jika belum pernah disimpan', () async {
    expect(await prefs.muat('u1'), isEmpty);
  });

  test('menyimpan dan memuat kembali', () async {
    await prefs.simpan('u1', {'a', 'b'});
    expect(await prefs.muat('u1'), {'a', 'b'});
  });

  test('terpisah per user', () async {
    await prefs.simpan('u1', {'a'});
    expect(await prefs.muat('u2'), isEmpty);
  });

  test('dipangkas ke batas, yang terlama dibuang', () async {
    final banyak = {for (var i = 0; i < 305; i++) 'k$i'};
    await prefs.simpan('u1', banyak);

    final hasil = await prefs.muat('u1');
    expect(hasil.length, NotifikasiBacaPrefs.batas);
    expect(hasil, contains('k304'));
    expect(hasil, isNot(contains('k0')));
  });
}
