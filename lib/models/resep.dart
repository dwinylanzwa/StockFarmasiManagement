import 'dart:typed_data';

abstract final class ResepLimits {
  /// Harus sama dengan batas di `firestore.rules` (700 KB).
  static const int maksBytes = 700 * 1024;

  /// Foto lebih kecil dari ini dianggap tidak terbaca oleh AI mock.
  static const int minBytesTerbaca = 20 * 1024;
}

/// Hasil pemeriksaan awal AI (simulasi). Bukan keputusan persetujuan.
enum HasilAiResep {
  terbaca('terbaca', 'Terbaca'),
  tidakTerbaca('tidakTerbaca', 'Tidak terbaca'),
  perluPemeriksaan('perluPemeriksaan', 'Perlu pemeriksaan apoteker');

  const HasilAiResep(this.kode, this.label);

  final String kode;
  final String label;

  /// `null` untuk kode kosong atau tidak dikenal.
  static HasilAiResep? dariKode(String? kode) {
    for (final h in values) {
      if (h.kode == kode) return h;
    }
    return null;
  }
}

class ResepAiHasil {
  const ResepAiHasil({
    required this.hasil,
    required this.catatan,
    this.temuan = const [],
  });

  final HasilAiResep hasil;
  final String catatan;

  /// Informasi yang "terdeteksi" (dummy).
  final List<String> temuan;
}

/// Foto resep yang sudah dikompres beserta hasil pemeriksaan AI.
/// Hanya hidup di memori sampai pesanan dibuat.
class ResepDraft {
  const ResepDraft({required this.foto, required this.ai});

  final Uint8List foto;
  final ResepAiHasil ai;

  /// Foto yang tidak terbaca harus diganti sebelum checkout.
  bool get bolehLanjut => ai.hasil != HasilAiResep.tidakTerbaca;
}