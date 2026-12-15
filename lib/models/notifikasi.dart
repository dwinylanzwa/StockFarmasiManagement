import 'package:equatable/equatable.dart';

/// Jenis notifikasi. Hanya mempengaruhi ikon.
enum NotifikasiTipe {
  konsultasi,
  stok,
  penggunaBaru,
  penugasan,
  edukasi,
}

/// Satu notifikasi, diturunkan dari data aplikasi (tidak disimpan di
/// server). [id] deterministik: kejadian yang sama selalu ber-id sama,
/// sehingga tidak dinotifikasi dua kali.
class Notifikasi extends Equatable {
  const Notifikasi({
    required this.id,
    required this.tipe,
    required this.judul,
    required this.isi,
    required this.rute,
    required this.waktu,
  });

  final String id;
  final NotifikasiTipe tipe;
  final String judul;
  final String isi;

  /// Path tujuan di aplikasi; kosong jika tidak ada.
  final String rute;
  final DateTime waktu;

  @override
  List<Object?> get props => [id, tipe, judul, isi, rute, waktu];
}