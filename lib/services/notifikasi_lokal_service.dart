import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../utils/stok_jadwal.dart';

/// Pembungkus notifikasi lokal: tampil langsung dan terjadwal.
class NotifikasiLokalService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// ID di bawah batas ini dipakai alarm terjadwal (yyyymmdd * 10 + 1/2),
  /// ID di atasnya untuk notifikasi langsung.
  static const int _batasLangsung = 1 << 30;

  static const AndroidNotificationDetails _android = AndroidNotificationDetails(
    'halobat_utama',
    'Notifikasi HalObat',
    channelDescription: 'Konsultasi, stok, dan informasi akun',
    importance: Importance.high,
    priority: Priority.high,
  );

  static int _idLangsung(String kunci) =>
      _batasLangsung + (kunci.hashCode & 0x3fffffff);

  /// [onTap] menerima payload (rute) saat notifikasi diketuk, termasuk saat
  /// aplikasi dibuka dari keadaan tertutup lewat notifikasi.
  Future<void> init({required void Function(String? payload) onTap}) async {
    tzdata.initializeTimeZones();

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      onTap(launch?.notificationResponse?.payload);
    }
  }

  Future<void> mintaIzin() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Menampilkan notifikasi sekarang. [kunci] yang sama menimpa notifikasi
  /// sebelumnya.
  Future<void> tampilkan({
    required String kunci,
    required String judul,
    required String isi,
    required String rute,
  }) {
    return _plugin.show(
      _idLangsung(kunci),
      judul,
      isi,
      const NotificationDetails(android: _android),
      payload: rute,
    );
  }

  /// Mengganti seluruh alarm terjadwal dengan [rencana]. Notifikasi yang
  /// sudah tampil di tray tidak disentuh.
  Future<void> jadwalkan(List<RencanaNotifikasi> rencana) async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id < _batasLangsung) await _plugin.cancel(p.id);
    }

    final lokasi = tz.getLocation('Asia/Jakarta');
    for (final r in rencana) {
      await _plugin.zonedSchedule(
        r.id,
        r.judul,
        r.isi,
        tz.TZDateTime(
          lokasi,
          r.waktu.year,
          r.waktu.month,
          r.waktu.day,
          r.waktu.hour,
          r.waktu.minute,
        ),
        const NotificationDetails(android: _android),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: r.rute,
      );
    }
  }

  Future<void> batalSemua() => _plugin.cancelAll();
}

final notifikasiLokalServiceProvider = Provider<NotifikasiLokalService>((ref) {
  return NotifikasiLokalService();
});