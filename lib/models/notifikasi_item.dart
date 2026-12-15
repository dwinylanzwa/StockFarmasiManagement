import 'package:equatable/equatable.dart';

/// Jenis notifikasi in-app.
enum NotifikasiJenis { pesanBaru, konsultasiBaru, konsultasiDiambil }

/// Satu notifikasi. Tidak disimpan di Firestore: dihitung dari data
/// konsultasi yang sudah ada (lihat `NotifikasiBuilder`).
class NotifikasiItem extends Equatable {
  const NotifikasiItem({
    required this.key,
    required this.jenis,
    required this.judul,
    required this.isi,
    required this.waktu,
    required this.konsultasiId,
  });

  /// Pengenal unik satu kejadian, dipakai untuk menandai "sudah dibaca".
  /// Berubah saat ada kejadian baru (mis. pesan baru), sehingga notif
  /// muncul lagi sebagai belum dibaca.
  final String key;
  final NotifikasiJenis jenis;
  final String judul;
  final String isi;
  final DateTime waktu;
  final String konsultasiId;

  @override
  List<Object?> get props => [key, jenis, judul, isi, waktu, konsultasiId];
}
