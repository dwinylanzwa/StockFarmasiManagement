import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../models/koordinat.dart';
import '../models/lokasi_state.dart';

/// Lokasi tidak bisa didapat karena [masalah].
class LokasiException implements Exception {
  const LokasiException(this.masalah);

  final LokasiMasalah masalah;

  @override
  String toString() => 'LokasiException: $masalah';
}

/// Pembungkus plugin GPS. Tidak menyimpan apa pun.
class LokasiService {
  const LokasiService();

  /// Mengambil lokasi saat ini. Meminta izin jika perlu.
  /// Melempar [LokasiException] jika gagal.
  Future<Koordinat> ambilLokasi() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LokasiException(LokasiMasalah.layananMati);
      }

      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.deniedForever) {
        throw const LokasiException(LokasiMasalah.ditolakPermanen);
      }
      if (izin == LocationPermission.denied) {
        throw const LokasiException(LokasiMasalah.ditolak);
      }

      final posisi = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return Koordinat(posisi.latitude, posisi.longitude);
    } on LokasiException {
      rethrow;
    } catch (_) {
      throw const LokasiException(LokasiMasalah.gagal);
    }
  }

  Future<void> bukaPengaturanLokasi() => Geolocator.openLocationSettings();

  Future<void> bukaPengaturanAplikasi() => Geolocator.openAppSettings();
}

final lokasiServiceProvider = Provider<LokasiService>((ref) {
  return const LokasiService();
});