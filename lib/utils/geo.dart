import 'dart:math';

import '../models/koordinat.dart';

/// Perhitungan geografi sederhana.
abstract final class Geo {
  static const double _radiusBumiMeter = 6371000;

  static double _radian(double derajat) => derajat * pi / 180;

  /// Jarak garis lurus dua titik dalam meter (rumus Haversine).
  static double jarakMeter(Koordinat a, Koordinat b) {
    final dLat = _radian(b.latitude - a.latitude);
    final dLon = _radian(b.longitude - a.longitude);
    final h = pow(sin(dLat / 2), 2) +
        cos(_radian(a.latitude)) *
            cos(_radian(b.latitude)) *
            pow(sin(dLon / 2), 2);
    return 2 * _radiusBumiMeter * asin(min(1.0, sqrt(h)));
  }
}