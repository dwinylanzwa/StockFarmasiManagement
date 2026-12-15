import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/notifikasi.dart';
import '../models/user_role.dart';
import '../navigation/app_router.dart';
import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_provider.dart';
import '../services/notifikasi_lokal_service.dart';
import '../utils/notifikasi_rute.dart';
import '../utils/stok_jadwal.dart';

class NotifikasiHost extends ConsumerStatefulWidget {
  const NotifikasiHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotifikasiHost> createState() => _NotifikasiHostState();
}

class _NotifikasiHostState extends ConsumerState<NotifikasiHost> {
  /// Rute dari notifikasi yang diketuk sebelum login selesai (mis.
  /// aplikasi dibuka dari keadaan tertutup).
  String? _pending;

  NotifikasiLokalService get _lokal => ref.read(notifikasiLokalServiceProvider);

  @override
  void initState() {
    super.initState();

    unawaited(
      _lokal.init(onTap: _buka).catchError((Object e) {
        debugPrint('[Notifikasi] Gagal inisialisasi: $e');
      }),
    );

    // Kejadian baru -> notifikasi sistem.
    ref
      ..listenManual<NotifikasiMeta>(
        notifikasiMetaProvider,
        (_, _) => _evaluasi(),
      )
      ..listenManual<List<Notifikasi>>(
        notifikasiItemsProvider,
        (_, _) => _evaluasi(),
      )
      // Pengingat kedaluwarsa terjadwal.
      ..listenManual<List<RencanaNotifikasi>?>(
        rencanaStokProvider,
        (_, rencana) {
          if (rencana == null) return;
          unawaited(
            _lokal.jadwalkan(rencana).catchError((Object e) {
              debugPrint('[Notifikasi] Gagal menjadwalkan: $e');
            }),
          );
        },
        fireImmediately: true,
      )
      // Login dan logout.
      ..listenManual<String?>(
        currentUserProvider.select((u) => u?.uid),
        (prev, next) {
          if (next == null) {
            // Logout: batalkan alarm agar tidak bocor ke user berikutnya.
            if (prev != null) unawaited(_lokal.batalSemua());
            return;
          }
          unawaited(_lokal.mintaIzin());
          _bukaPending();
        },
        fireImmediately: true,
      )
      // Penugasan atau perubahan role oleh Superadmin.
      ..listenManual<AppUser?>(currentUserProvider, _cekPenugasan);
  }

  void _evaluasi() {
    final user = ref.read(currentUserProvider);
    final meta = ref.read(notifikasiMetaProvider);
    if (user == null || !meta.siap) return;

    final baru = ref
        .read(notifikasiItemsProvider)
        .where(
          (n) => !meta.notified.contains(n.id) && !n.waktu.isBefore(meta.since),
        )
        .toList();
    if (baru.isEmpty) return;

    if (baru.length <= 3) {
      for (final n in baru) {
        unawaited(
          _lokal.tampilkan(
            kunci: n.id,
            judul: n.judul,
            isi: n.isi,
            rute: n.rute,
          ),
        );
      }
    } else {
      unawaited(
        _lokal.tampilkan(
          kunci: 'ringkasan-${DateTime.now().millisecondsSinceEpoch}',
          judul: 'HalObat',
          isi: '${baru.length} notifikasi baru',
          rute: RoutePaths.notifikasiFor(user.role),
        ),
      );
    }
    ref.read(notifikasiMetaProvider.notifier).catat(baru.map((n) => n.id));
  }

  void _cekPenugasan(AppUser? prev, AppUser? next) {
    if (prev == null || next == null || prev.uid != next.uid) return;
    if (prev.role == next.role && prev.apotekId == next.apotekId) return;

    final penugasan = next.role == UserRole.apoteker && next.apotekId != null;
    unawaited(
      _lokal.tampilkan(
        kunci: 'akses-${DateTime.now().millisecondsSinceEpoch}',
        judul: penugasan ? 'Penugasan apotek' : 'Akses akun diubah',
        isi: penugasan
            ? 'Anda ditugaskan di sebuah apotek.'
            : 'Role Anda sekarang ${next.role.label}.',
        rute: RoutePaths.homeFor(next.role),
      ),
    );
  }

  void _buka(String? rute) {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _pending = rute;
      return;
    }
    final aman = NotifikasiRute.aman(rute, user.role);
    if (aman == null) return;
    ref.read(routerProvider).go(aman);
  }

  void _bukaPending() {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _buka(pending);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}