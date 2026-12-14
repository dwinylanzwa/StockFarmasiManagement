import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/koordinat.dart';
import 'package:halobat/utils/geo.dart';

void main() {
  test('titik yang sama berjarak 0', () {
    const medan = Koordinat(3.5952, 98.6722);
    expect(Geo.jarakMeter(medan, medan), 0);
  });

  test('1 derajat lintang sekitar 111,2 km', () {
    final jarak = Geo.jarakMeter(const Koordinat(0, 100), const Koordinat(1, 100));
    expect(jarak, closeTo(111195, 300));
  });

  test('simetris dan menangani lintas bujur', () {
    const a = Koordinat(3.5952, 98.6722);
    const b = Koordinat(-6.2088, 106.8456);
    expect(Geo.jarakMeter(a, b), closeTo(Geo.jarakMeter(b, a), 0.001));
    // Medan ke Jakarta sekitar 1.400 km garis lurus.
    expect(Geo.jarakMeter(a, b), inInclusiveRange(1300000, 1500000));
  });
}