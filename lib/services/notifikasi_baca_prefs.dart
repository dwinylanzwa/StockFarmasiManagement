import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan key notifikasi yang sudah dibaca, di HP (bukan Firestore).
/// Dipisah per user, jadi ganti akun tidak saling mengganggu.
class NotifikasiBacaPrefs {
  /// Batas jumlah key tersimpan; yang terlama dibuang agar tidak menumpuk.
  static const int batas = 300;

  static String _kunci(String uid) => 'notif_dibaca_$uid';

  Future<Set<String>> muat(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kunci(uid)) ?? const <String>[]).toSet();
  }

  Future<void> simpan(String uid, Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final list = keys.toList();
    final dipangkas =
        list.length > batas ? list.sublist(list.length - batas) : list;
    await prefs.setStringList(_kunci(uid), dipangkas);
  }
}
