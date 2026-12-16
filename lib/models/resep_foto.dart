import 'dart:typed_data';

import 'resep.dart';

/// Foto resep yang tersimpan di pesanan, dibaca Apoteker.
class ResepFoto {
  const ResepFoto({required this.foto, required this.ai, required this.catatan});

  final Uint8List foto;

  /// `null` jika kode hasil tidak dikenal.
  final HasilAiResep? ai;
  final String catatan;
}