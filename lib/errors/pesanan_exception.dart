/// Kesalahan yang aman ditampilkan langsung ke Pengguna.
class PesananException implements Exception {
  const PesananException(this.message);

  final String message;

  @override
  String toString() => message;
}