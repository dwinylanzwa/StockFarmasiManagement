import 'package:url_launcher/url_launcher.dart';

/// Membuka aplikasi peta di perangkat untuk navigasi ke suatu titik.
abstract final class MapLauncher {
  /// Tautan petunjuk arah Google Maps (tanpa API key). Dibuka di aplikasi
  /// Google Maps jika terpasang, atau di browser.
  static Uri directionsUri(double latitude, double longitude) {
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination':
          '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}',
    });
  }

  /// `true` jika berhasil membuka aplikasi peta atau browser.
  static Future<bool> openDirections(double latitude, double longitude) async {
    try {
      return await launchUrl(
        directionsUri(latitude, longitude),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}