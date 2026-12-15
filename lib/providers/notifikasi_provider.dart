import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notifikasi.dart';
import '../models/user_role.dart';
import '../services/notifikasi_prefs.dart';
import '../utils/notifikasi_sumber.dart';
import '../utils/stok_jadwal.dart';
import 'current_user_provider.dart';
import 'edukasi_provider.dart';
import 'konsultasi_provider.dart';
import 'stok_provider.dart';
import 'user_admin_provider.dart';

/// Status notifikasi lokal milik user yang sedang login.
class NotifikasiMeta extends Equatable {
  const NotifikasiMeta({
    required this.siap,
    required this.since,
    required this.lastRead,
    required this.notified,
  });

  static final NotifikasiMeta kosong = NotifikasiMeta(
    siap: false,
    since: DateTime.fromMillisecondsSinceEpoch(0),
    lastRead: DateTime.fromMillisecondsSinceEpoch(0),
    notified: const [],
  );

  /// `false` sampai data tersimpan selesai dimuat.
  final bool siap;

  /// Hanya kejadian sesudah waktu ini yang memunculkan popup.
  final DateTime since;
  final DateTime lastRead;

  /// ID kejadian yang sudah dinotifikasi.
  final List<String> notified;

  NotifikasiMeta copyWith({DateTime? lastRead, List<String>? notified}) {
    return NotifikasiMeta(
      siap: siap,
      since: since,
      lastRead: lastRead ?? this.lastRead,
      notified: notified ?? this.notified,
    );
  }

  @override
  List<Object?> get props => [siap, since, lastRead, notified];
}

class NotifikasiMetaNotifier extends Notifier<NotifikasiMeta> {
  static const int _maksTercatat = 200;

  final NotifikasiPrefs _prefs = NotifikasiPrefs();
  String? _uid;

  @override
  NotifikasiMeta build() {
    // Berganti user atau logout membangun ulang state ke kosong.
    final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
    _uid = uid;
    if (uid != null) Future<void>.microtask(() => _muat(uid));
    return NotifikasiMeta.kosong;
  }

  Future<void> _muat(String uid) async {
    try {
      final data = await _prefs.muat(uid, DateTime.now());
      if (_uid != uid) return;
      state = NotifikasiMeta(
        siap: true,
        since: data.since,
        lastRead: data.lastRead,
        notified: data.notified,
      );
    } catch (_) {
      // Tanpa penyimpanan lokal, notifikasi tidak dimunculkan (tidak ganda).
    }
  }

  /// Menandai [ids] sudah dinotifikasi.
  void catat(Iterable<String> ids) {
    final uid = _uid;
    if (uid == null || !state.siap) return;

    var daftar = [...state.notified, ...ids];
    if (daftar.length > _maksTercatat) {
      daftar = daftar.sublist(daftar.length - _maksTercatat);
    }
    state = state.copyWith(notified: daftar);
    unawaited(_prefs.simpanNotified(uid, daftar));
  }

  void tandaiSemuaDibaca() {
    final uid = _uid;
    if (uid == null || !state.siap) return;

    final sekarang = DateTime.now();
    state = state.copyWith(lastRead: sekarang);
    unawaited(_prefs.simpanLastRead(uid, sekarang));
  }
}

final notifikasiMetaProvider =
    NotifierProvider<NotifikasiMetaNotifier, NotifikasiMeta>(
  NotifikasiMetaNotifier.new,
);

/// Notifikasi user saat ini, diturunkan dari data yang sudah dibaca
/// aplikasi. Hanya sumber milik role-nya yang dipantau.
final notifikasiItemsProvider = Provider.autoDispose<List<Notifikasi>>((ref) {
  final me = ref.watch(currentUserProvider);
  if (me == null) return const [];

  final daftar = switch (me.role) {
    UserRole.pengguna => NotifikasiSumber.untukPengguna(
        uid: me.uid,
        konsultasi: ref.watch(myKonsultasiStreamProvider).valueOrNull ?? [],
        edukasi: ref.watch(activeEdukasiStreamProvider).valueOrNull ?? [],
      ),
    UserRole.apoteker => NotifikasiSumber.untukApoteker(
        uid: me.uid,
        antrean: ref.watch(antreanKonsultasiStreamProvider).valueOrNull ?? [],
        ditangani:
            ref.watch(ditanganiKonsultasiStreamProvider).valueOrNull ?? [],
        stok: ref.watch(myStokProvider).valueOrNull ?? {},
        now: DateTime.now(),
      ),
    UserRole.superadmin => NotifikasiSumber.untukSuperadmin(
        uid: me.uid,
        users: ref.watch(usersStreamProvider).valueOrNull ?? [],
      ),
  };
  return NotifikasiSumber.urutkan(daftar);
});

/// Jumlah notifikasi sesudah terakhir kali kotak masuk dibuka.
final jumlahBelumDibacaProvider = Provider.autoDispose<int>((ref) {
  final meta = ref.watch(notifikasiMetaProvider);
  if (!meta.siap) return 0;
  return ref
      .watch(notifikasiItemsProvider)
      .where((n) => n.waktu.isAfter(meta.lastRead))
      .length;
});

/// Rencana alarm kedaluwarsa. `null` selama stok belum termuat (jangan
/// menimpa alarm yang ada), dan kosong untuk role selain Apoteker.
final rencanaStokProvider =
    Provider.autoDispose<List<RencanaNotifikasi>?>((ref) {
  final me = ref.watch(currentUserProvider);
  if (me == null) return null;
  if (me.role != UserRole.apoteker) return const [];

  final stok = ref.watch(myStokProvider).valueOrNull;
  if (stok == null) return null;
  return StokJadwal.rencana(stok, DateTime.now());
});