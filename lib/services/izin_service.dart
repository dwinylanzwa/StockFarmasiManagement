import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

enum IzinJenis {
  kamera('kamera'),
  galeri('galeri foto');

  const IzinJenis(this.label);

  final String label;
}

enum IzinStatus { diberikan, ditolak, ditolakPermanen }

/// Pembungkus izin runtime. Tidak menyimpan apa pun.
class IzinService {
  const IzinService();

  Permission _izin(IzinJenis jenis) => switch (jenis) {
        IzinJenis.kamera => Permission.camera,
        IzinJenis.galeri => Permission.photos,
      };

  /// Akses terbatas (limited) dianggap cukup: foto yang dipilih tetap bisa dibaca.
  static IzinStatus _petakan(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return IzinStatus.diberikan;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return IzinStatus.ditolakPermanen;
    }
    return IzinStatus.ditolak;
  }

  Future<IzinStatus> cek(IzinJenis jenis) async =>
      _petakan(await _izin(jenis).status);

  /// Memunculkan dialog izin sistem.
  Future<IzinStatus> minta(IzinJenis jenis) async =>
      _petakan(await _izin(jenis).request());

  Future<bool> bukaPengaturan() => openAppSettings();
}

final izinServiceProvider = Provider<IzinService>((ref) => const IzinService());