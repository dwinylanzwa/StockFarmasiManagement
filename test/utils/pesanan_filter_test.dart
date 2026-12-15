import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/pesanan.dart';
import 'package:halobat/utils/pesanan_filter.dart';

void main() {
  test('setiap status cocok dengan tepat satu filter selain Semua', () {
    for (final s in StatusPesanan.values) {
      final cocok = FilterPesanan.values
          .where((f) => f != FilterPesanan.semua && f.cocok(s))
          .toList();
      expect(cocok, hasLength(1), reason: s.kode);
    }
  });

  test('perlu tindakan hanya verifikasi resep dan diproses', () {
    expect(FilterPesanan.perluTindakan.cocok(StatusPesanan.diproses), isTrue);
    expect(
      FilterPesanan.perluTindakan.cocok(StatusPesanan.menungguVerifikasiResep),
      isTrue,
    );
    expect(FilterPesanan.perluTindakan.cocok(StatusPesanan.dikemas), isFalse);
  });

  test('Semua cocok untuk semua status', () {
    for (final s in StatusPesanan.values) {
      expect(FilterPesanan.semua.cocok(s), isTrue);
    }
  });
}