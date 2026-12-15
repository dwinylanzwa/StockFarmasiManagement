/// Format tampilan bersama.
abstract final class Formatters {
  /// Contoh: `05/03/2026`.
  static String date(DateTime value) {
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    return '$d/$m/${value.year}';
  }

    /// Contoh: `14.05`.
  static String time(DateTime value) {
    final h = value.hour.toString().padLeft(2, '0');
    final m = value.minute.toString().padLeft(2, '0');
    return '$h.$m';
  }

  /// Contoh: `05/03/2026 14.05`.
  static String dateTime(DateTime value) => '${date(value)} ${time(value)}';
    /// Contoh: `850 m`, `1,2 km`, `8.500 km`.
  static String jarak(double meter) {
    final dibulatkan = (meter / 10).round() * 10;
    if (dibulatkan == 0) return '<10 m';
    if (dibulatkan < 1000) return '$dibulatkan m';

    final km = meter / 1000;
    if (km < 100) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';

    final ribuan = km.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return '$ribuan km';
  }

  /// Contoh: `Rp 12.500`.
  static String rupiah(int nilai) {
    final digits = nilai.abs().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return '${nilai < 0 ? '-' : ''}Rp $digits';
  }

  /// Contoh: `#A1B2C3`.
  static String nomorPesanan(String id) {
    final pendek = id.length < 6 ? id : id.substring(0, 6);
    return '#${pendek.toUpperCase()}';
  }
}