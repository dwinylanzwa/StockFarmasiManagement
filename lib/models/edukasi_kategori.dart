/// Kategori artikel edukasi. Nilai [value] disimpan di Firestore dan
/// tidak boleh diubah setelah rilis.
enum EdukasiKategori {
  penyalahgunaan('penyalahgunaan', 'Pencegahan Penyalahgunaan'),
  obatAman('obat_aman', 'Penggunaan Obat Aman'),
  penyimpanan('penyimpanan', 'Penyimpanan Obat'),
  umum('umum', 'Kesehatan Umum');

  const EdukasiKategori(this.value, this.label);

  final String value;
  final String label;

  /// Melempar [FormatException] jika [value] tidak dikenal (*fail closed*).
  static EdukasiKategori fromValue(String value) {
    for (final kategori in EdukasiKategori.values) {
      if (kategori.value == value) return kategori;
    }
    throw FormatException('Kategori edukasi tidak dikenal: "$value"');
  }
}