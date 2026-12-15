import '../models/user_role.dart';

/// Semua path rute aplikasi di satu tempat (tanpa magic string).
abstract final class RoutePaths {
  // Umum
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
    /// Kotak masuk notifikasi milik [role], di bawah tab dashboard-nya.
  static String notifikasiFor(UserRole role) => '${basePath(role)}/notifikasi';

  // Pengguna
  static const String pengguna = '/pengguna';
  static const String penggunaObat = '/pengguna/obat';
  static const String penggunaEdukasi = '/pengguna/edukasi';
  static const String penggunaKonsultasi = '/pengguna/konsultasi';
  static const String penggunaProfile = '/pengguna/profile';
  static const String penggunaKeranjang = '/pengguna/obat/keranjang';

  // Apoteker
  static const String apoteker = '/apoteker';
  static const String apotekerObat = '/apoteker/obat';
  static const String apotekerStok = '/apoteker/stok';
  static const String apotekerKonsultasi = '/apoteker/konsultasi';
  static const String apotekerProfile = '/apoteker/profile';
  static const String apotekerStokRiwayat = '/apoteker/stok/riwayat';
  static String apotekerStokDetail(String obatId) => '$apotekerStok/$obatId';

  // Superadmin
  static const String superadmin = '/superadmin';
  static const String superadminUsers = '/superadmin/users';
  static const String superadminApoteker = '/superadmin/apoteker';
  static const String superadminSettings = '/superadmin/settings';
  static const String superadminProfile = '/superadmin/profile';

  // Edukasi
  static String penggunaEdukasiDetail(String id) => '$penggunaEdukasi/$id';
  static const String apotekerEdukasi = '/apoteker/edukasi';
  static const String apotekerEdukasiTambah = '/apoteker/edukasi/tambah';
  static String apotekerEdukasiDetail(String id) => '$apotekerEdukasi/$id';

  // Konsultasi
  static const String penggunaKonsultasiBaru = '/pengguna/konsultasi/baru';
  static String penggunaKonsultasiDetail(String id) =>
      '$penggunaKonsultasi/$id';
  static String apotekerKonsultasiDetail(String id) =>
      '$apotekerKonsultasi/$id';

  // Kelola apotek (Superadmin)
  static const String superadminApotek = '/superadmin/settings/apotek';
  static const String superadminApotekTambah =
      '/superadmin/settings/apotek/tambah';
  static String superadminApotekDetail(String id) => '$superadminApotek/$id';

  // kelola pesanan
  static const String penggunaResep = '/pengguna/obat/resep';
  static const String penggunaCheckout = '/pengguna/obat/checkout';
  static const String penggunaPembayaran = '/pengguna/obat/pembayaran';
  static const String penggunaPesanan = '/pengguna/pesanan';
  static String penggunaPesananDetail(String id) => '$penggunaPesanan/$id';

  static const String apotekerPesanan = '/apoteker/pesanan';
  static String apotekerPesananDetail(String id) => '$apotekerPesanan/$id';

  static String pembayaranDi(String pesananId) =>
      '$penggunaPembayaran/$pesananId';

  /// Path induk (area) milik sebuah [role].
  ///
  /// `switch` ini exhaustive: menambah role baru di [UserRole] akan
  /// menimbulkan error kompilasi di sini sampai base path-nya didaftarkan.
  static String basePath(UserRole role) => switch (role) {
        UserRole.pengguna => pengguna,
        UserRole.apoteker => apoteker,
        UserRole.superadmin => superadmin,
      };

  /// Halaman utama (dashboard) untuk [role].
  static String homeFor(UserRole role) => basePath(role);
  
    /// Layar notifikasi untuk [role].
  static String notifikasiFor(UserRole role) => '${basePath(role)}/notifikasi';

  /// Halaman yang hanya masuk akal untuk user yang BELUM login.
  static bool isPublic(String location) =>
      location == login || location == register;

  /// Halaman yang tidak boleh dibuka lagi oleh user yang SUDAH login.
  static bool isEntryPoint(String location) =>
      location == '/' || location == splash || isPublic(location);

  /// Mengembalikan role pemilik area dari [location], atau `null` jika
  /// bukan area role mana pun.
  static UserRole? ownerOf(String location) {
    for (final role in UserRole.values) {
      final base = basePath(role);
      if (location == base || location.startsWith('$base/')) return role;
    }
    return null;
  }
    // Detail obat (Pengguna) dan form obat (Apoteker)
  static String penggunaObatDetail(String id) => '$penggunaObat/$id';
  static const String apotekerObatTambah = '/apoteker/obat/tambah';
  static String apotekerObatDetail(String id) => '$apotekerObat/$id';
}