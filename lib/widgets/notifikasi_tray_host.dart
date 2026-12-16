import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/notifikasi_item.dart';
import '../models/user_role.dart';
import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_inapp_provider.dart';
import '../services/notifikasi_tray_service.dart';

/// Membungkus halaman setelah login. Memantau notifikasi dan
/// memunculkannya di bar atas HP:
/// - saat pertama masuk: satu notif ringkasan (jika ada yang belum dibaca)
/// - setelah itu: satu notif untuk setiap kejadian baru
class NotifikasiTrayHost extends ConsumerStatefulWidget {
  const NotifikasiTrayHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotifikasiTrayHost> createState() => _NotifikasiTrayHostState();
}

class _NotifikasiTrayHostState extends ConsumerState<NotifikasiTrayHost> {
  /// Payload khusus untuk notif ringkasan: buka daftar notifikasi.
  static const _payloadRingkasan = 'notifikasi';

  late final NotifikasiTrayService _tray;
  bool _trayInit = false;
  bool _awalSelesai = false;
  final Set<String> _diumumkan = {};

  @override
  void initState() {
    super.initState();
    _tray = ref.read(notifikasiTrayServiceProvider);
    _tray.onTap = _bukaDariNotif;
    _tray.init().then((_) {
      if (!mounted) return;
      _trayInit = true;
      _periksa();
    });
  }

  @override
  void dispose() {
    _tray.onTap = null;
    super.dispose();
  }

  void _bukaDariNotif(String? payload) {
    final me = ref.read(currentUserProvider);
    if (payload == null || me == null || !mounted) return;

    if (payload == _payloadRingkasan) {
      context.go(RoutePaths.notifikasiFor(me.role));
      return;
    }
    final path = switch (me.role) {
      UserRole.pengguna => RoutePaths.penggunaKonsultasiDetail(payload),
      UserRole.apoteker => RoutePaths.apotekerKonsultasiDetail(payload),
      UserRole.superadmin => null,
    };
    if (path != null) context.go(path);
  }

  void _periksa() {
    if (!_trayInit || !ref.read(notifikasiSiapProvider)) return;
    final belum = ref.read(notifikasiBelumDibacaProvider);

    if (!_awalSelesai) {
      _awalSelesai = true;
      _diumumkan.addAll(belum.map((e) => e.key));
      if (belum.length == 1) {
        _tampilkan(belum.first);
      } else if (belum.length > 1) {
        _tray.tampilkan(
          id: 0,
          judul: 'HalObat',
          isi: 'Kamu punya ${belum.length} notifikasi belum dibaca',
          payload: _payloadRingkasan,
        );
      }
      return;
    }

    for (final item in belum) {
      if (_diumumkan.add(item.key)) _tampilkan(item);
    }
  }

  void _tampilkan(NotifikasiItem item) {
    _tray.tampilkan(
      id: item.key.hashCode & 0x7fffffff,
      judul: item.judul,
      isi: item.isi,
      payload: item.konsultasiId,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(notifikasiSiapProvider, (_, _) => _periksa())
      ..listen(notifikasiBelumDibacaProvider, (_, _) => _periksa());
    return widget.child;
  }
}
