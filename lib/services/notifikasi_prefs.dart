import 'package:shared_preferences/shared_preferences.dart';

typedef NotifikasiPrefsData = ({
  DateTime since,
  DateTime lastRead,
  List<String> notified,
});

/// Penyimpanan lokal status notifikasi per user.
class NotifikasiPrefs {
  static String _kunci(String uid, String field) => 'notif_${uid}_$field';

  /// Memuat data user. Login pertama: `since` dan `lastRead` diisi [now],
  /// sehingga riwayat lama tidak dianggap baru.
  Future<NotifikasiPrefsData> muat(String uid, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    final sinceMs = prefs.getInt(_kunci(uid, 'since'));

    if (sinceMs == null) {
      await prefs.setInt(_kunci(uid, 'since'), now.millisecondsSinceEpoch);
      await prefs.setInt(_kunci(uid, 'lastRead'), now.millisecondsSinceEpoch);
      return (since: now, lastRead: now, notified: <String>[]);
    }

    final readMs = prefs.getInt(_kunci(uid, 'lastRead')) ?? sinceMs;
    return (
      since: DateTime.fromMillisecondsSinceEpoch(sinceMs),
      lastRead: DateTime.fromMillisecondsSinceEpoch(readMs),
      notified: prefs.getStringList(_kunci(uid, 'notified')) ?? <String>[],
    );
  }

  Future<void> simpanLastRead(String uid, DateTime waktu) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kunci(uid, 'lastRead'), waktu.millisecondsSinceEpoch);
  }

  Future<void> simpanNotified(String uid, List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kunci(uid, 'notified'), ids);
  }
}