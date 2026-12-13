/// Status sebuah konsultasi. Nilai [value] disimpan di Firestore dan
/// tidak boleh diubah setelah rilis.
enum KonsultasiStatus {
  menunggu('menunggu', 'Menunggu'),
  diproses('diproses', 'Diproses'),
  selesai('selesai', 'Selesai');

  const KonsultasiStatus(this.value, this.label);

  final String value;
  final String label;

  /// Melempar [FormatException] jika [value] tidak dikenal (*fail closed*).
  static KonsultasiStatus fromValue(String value) {
    for (final status in KonsultasiStatus.values) {
      if (status.value == value) return status;
    }
    throw FormatException('Status konsultasi tidak dikenal: "$value"');
  }
}