import 'package:equatable/equatable.dart';

/// Jenis notifikasi in-app.
enum NotifikasiJenis {
  pesanBaru,
  konsultasiBaru,
  konsultasiDiambil,
  artikelBaru,
  resepDisetujui,
  resepDitolak,
  pesananDiproses,
  pesananDikirim,
  pesananSelesai,
  pesananBaru,
  pembayaranDiterima,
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
    this.pesananId = '',
  });

  final String key;
  final NotifikasiJenis jenis;
  final String judul;
  final String isi;
  final DateTime waktu;
  final String konsultasiId;
  final String artikelId;
  final String pesananId;

  @override
  List<Object?> get props => [
    key,
    jenis,
    judul,
    isi,
    waktu,
    konsultasiId,
    artikelId,
    pesananId,
  ];
}
