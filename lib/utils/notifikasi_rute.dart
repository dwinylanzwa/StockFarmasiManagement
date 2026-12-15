import '../models/user_role.dart';
import '../navigation/route_paths.dart';

/// Validasi rute yang datang dari notifikasi.
abstract final class NotifikasiRute {
  /// Mengembalikan [rute] jika aman dibuka oleh [role], atau `null`.
  ///
  /// Aman berarti path internal (diawali satu `/`, tanpa skema atau host)
  /// dan berada di area milik [role].
  static String? aman(String? rute, UserRole role) {
    if (rute == null || rute.isEmpty) return null;
    if (!rute.startsWith('/') || rute.startsWith('//')) return null;

    final Uri uri;
    try {
      uri = Uri.parse(rute);
    } on FormatException {
      return null;
    }
    if (uri.hasScheme || uri.hasAuthority) return null;

    return RoutePaths.ownerOf(uri.path) == role ? rute : null;
  }
}