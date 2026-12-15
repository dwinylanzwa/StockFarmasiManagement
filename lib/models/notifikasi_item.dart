import 'package:equatable/equatable.dart';

/// Jenis notifikasi in-app.
enum NotifikasiJenis {
  pesanBaru,
  konsultasiBaru,
  konsultasiDiambil,
  artikelBaru,
}

/// Satu notifikasi.
class NotifikasiItem extends Equatable {
  const NotifikasiItem({
    required this.key,
    required this.jenis,
    required this.judul,
    required this.isi,
    required this.waktu,
    this.konsultasiId = '',
    this.artikelId = '',
  });

  final String key;
  final NotifikasiJenis jenis;
  final String judul;
  final String isi;
  final DateTime waktu;
  final String konsultasiId;
  final String artikelId;

  @override
  List<Object?> get props => [
    key,
    jenis,
    judul,
    isi,
    waktu,
    konsultasiId,
    artikelId,
  ];
}
