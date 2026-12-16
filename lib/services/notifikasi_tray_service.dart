import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Memunculkan notifikasi di bar atas HP (lokal, tanpa cloud).
///
/// Hanya aktif di Android. Di platform lain semua method tidak melakukan
/// apa-apa, jadi aman dipanggil dari mana saja.
class NotifikasiTrayService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _siap = false;

  /// Dipanggil saat notifikasi di bar HP diketuk. Berisi payload-nya.
  void Function(String? payload)? onTap;

  static bool get _didukung =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Menyiapkan plugin dan meminta izin notifikasi (Android 13+).
  Future<void> init() async {
    if (!_didukung || _siap) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) =>
            onTap?.call(response.payload),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _siap = true;
    } on Object catch (e) {
      debugPrint('[NotifikasiTrayService] Gagal init: $e');
    }
  }

  Future<void> tampilkan({
    required int id,
    required String judul,
    required String isi,
    String? payload,
  }) async {
    if (!_siap) return;
    try {
      await _plugin.show(
        id: id,
        title: judul,
        body: isi,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'konsultasi',
            'Konsultasi',
            channelDescription: 'Pesan dan status konsultasi',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        payload: payload,
      );
    } on Object catch (e) {
      debugPrint('[NotifikasiTrayService] Gagal menampilkan: $e');
    }
  }
}

final notifikasiTrayServiceProvider = Provider<NotifikasiTrayService>((ref) {
  return NotifikasiTrayService();
});
