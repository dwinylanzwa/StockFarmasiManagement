import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/keranjang.dart';

/// Penyimpanan lokal keranjang per user, agar tidak hilang saat aplikasi
/// ditutup. Data rusak dianggap keranjang kosong.
class KeranjangPrefs {
  static String _kunci(String uid) => 'keranjang_$uid';

  Future<Keranjang> muat(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kunci(uid));
    if (raw == null) return const Keranjang();
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return const Keranjang();
      return Keranjang.fromJson(json);
    } on FormatException {
      return const Keranjang();
    }
  }

  Future<void> simpan(String uid, Keranjang keranjang) async {
    final prefs = await SharedPreferences.getInstance();
    if (keranjang.kosong) {
      await prefs.remove(_kunci(uid));
      return;
    }
    await prefs.setString(_kunci(uid), jsonEncode(keranjang.toJson()));
  }
}