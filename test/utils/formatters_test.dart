import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/utils/formatters.dart';

void main() {
  test('jarak dalam meter dibulatkan ke 10 terdekat', () {
    expect(Formatters.jarak(4), '<10 m');
    expect(Formatters.jarak(852), '850 m');
  });

  test('jarak dalam kilometer memakai koma desimal', () {
    expect(Formatters.jarak(1234), '1,2 km');
    expect(Formatters.jarak(15000), '15,0 km');
  });

  test('jarak sangat jauh memakai pemisah ribuan', () {
    expect(Formatters.jarak(8500000), '8.500 km');
  });
}