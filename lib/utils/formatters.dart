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
}