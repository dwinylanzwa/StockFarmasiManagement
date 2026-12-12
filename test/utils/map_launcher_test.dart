import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/utils/map_launcher.dart';

void main() {
  test('tautan rute berisi tujuan dengan koordinat', () {
    final uri = MapLauncher.directionsUri(3.5952, 98.6722);
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['api'], '1');
    expect(uri.queryParameters['destination'], '3.595200,98.672200');
  });
}