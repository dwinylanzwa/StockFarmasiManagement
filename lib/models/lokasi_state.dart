import 'koordinat.dart';

/// Penyebab lokasi tidak bisa didapat.
enum LokasiMasalah {
  /// Layanan lokasi (GPS) di perangkat mati.
  layananMati,

  /// Izin ditolak, tetapi masih bisa diminta lagi.
  ditolak,

  /// Izin ditolak permanen; hanya bisa diubah lewat pengaturan aplikasi.
  ditolakPermanen,

  /// Gagal atau kehabisan waktu.
  gagal,
}

/// Status lokasi Pengguna. Hanya disimpan di memori.
sealed class LokasiState {
  const LokasiState();
}

final class LokasiBelumDiminta extends LokasiState {
  const LokasiBelumDiminta();
}

final class LokasiMemuat extends LokasiState {
  const LokasiMemuat();
}

final class LokasiTersedia extends LokasiState {
  const LokasiTersedia(this.koordinat);

  final Koordinat koordinat;
}

final class LokasiBermasalah extends LokasiState {
  const LokasiBermasalah(this.masalah);

  final LokasiMasalah masalah;
}