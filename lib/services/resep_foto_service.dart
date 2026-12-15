import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../errors/pesanan_exception.dart';
import '../models/resep.dart';

class ResepFotoService {
  ResepFotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// `null` jika Pengguna membatalkan. Melempar [PesananException] jika
  /// foto tidak bisa dibaca atau terlalu besar.
  Future<Uint8List?> ambil(ImageSource sumber) async {
    final file = await _picker.pickImage(
      source: sumber,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (bytes.length <= ResepLimits.maksBytes && _adalahJpeg(bytes)) {
      return bytes;
    }

    final hasil = await compute(_kompres, bytes);
    if (hasil == null) {
      throw const PesananException(
        'Foto tidak bisa diproses. Coba foto lain atau ambil ulang.',
      );
    }
    return hasil;
  }

  static bool _adalahJpeg(Uint8List b) =>
      b.length > 2 && b[0] == 0xFF && b[1] == 0xD8;
}

/// Top-level agar bisa dijalankan di isolate. `null` jika gagal.
Uint8List? _kompres(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final tegak = img.bakeOrientation(decoded);

  for (final lebar in const [1280, 1024, 800]) {
    final gambar =
        tegak.width > lebar ? img.copyResize(tegak, width: lebar) : tegak;
    for (final kualitas in const [70, 50]) {
      final hasil = img.encodeJpg(gambar, quality: kualitas);
      if (hasil.length <= ResepLimits.maksBytes) return hasil;
    }
  }
  return null;
}