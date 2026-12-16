import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/edukasi.dart';
import '../models/konsultasi.dart';
import '../models/notifikasi_item.dart';
import '../models/pesanan.dart';
import '../models/user_role.dart';
import '../services/notifikasi_baca_prefs.dart';
import '../utils/notifikasi_builder.dart';
import 'current_user_provider.dart';
import 'edukasi_provider.dart';
import 'konsultasi_provider.dart';
import 'pesanan_daftar_provider.dart';

final notifikasiBacaPrefsProvider = Provider<NotifikasiBacaPrefs>((ref) {
  return NotifikasiBacaPrefs();
});

final notifikasiListProvider = Provider<List<NotifikasiItem>>((ref) {
  final me = ref.watch(currentUserProvider);
  if (me == null) return const [];

  final List<AsyncValue<List<Konsultasi>>> sumber = switch (me.role) {
    UserRole.pengguna => [ref.watch(myKonsultasiStreamProvider)],
    UserRole.apoteker => [
      ref.watch(antreanKonsultasiStreamProvider),
      ref.watch(ditanganiKonsultasiStreamProvider),
    ],
    UserRole.superadmin => const [],
  };

  final konsultasi = [for (final s in sumber) ...?s.valueOrNull];

  final artikel = me.role == UserRole.pengguna
      ? ref.watch(activeEdukasiStreamProvider).valueOrNull ?? <Edukasi>[]
      : <Edukasi>[];

  final List<AsyncValue<List<Pesanan>>> sumberPesanan = switch (me.role) {
    UserRole.pengguna => [ref.watch(myPesananProvider)],
    UserRole.apoteker => [ref.watch(pesananApotekProvider)],
    UserRole.superadmin => const [],
  };

  final pesanan = [for (final s in sumberPesanan) ...?s.valueOrNull];

  return NotifikasiBuilder.dari(
    konsultasi: konsultasi,
    me: me,
    artikel: artikel,
    pesanan: pesanan,
  );
});

class DibacaNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
    if (uid == null) return <String>{};
    return ref.read(notifikasiBacaPrefsProvider).muat(uid);
  }

  Future<void> tandaiDibaca(Iterable<String> keys) async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    final sekarang = await future;
    final baru = {...sekarang, ...keys};
    if (baru.length == sekarang.length) return;

    state = AsyncData(baru);
    await ref.read(notifikasiBacaPrefsProvider).simpan(uid, baru);
  }

  Future<void> tandaiSemuaDibaca() {
    final keys = ref.read(notifikasiListProvider).map((e) => e.key);
    return tandaiDibaca(keys);
  }
}

final notifikasiDibacaProvider =
    AsyncNotifierProvider<DibacaNotifier, Set<String>>(DibacaNotifier.new);

final notifikasiBelumDibacaProvider = Provider<List<NotifikasiItem>>((ref) {
  final dibaca = ref.watch(notifikasiDibacaProvider).valueOrNull;
  if (dibaca == null) return const [];

  return ref
      .watch(notifikasiListProvider)
      .where((e) => !dibaca.contains(e.key))
      .toList();
});

final notifikasiSiapProvider = Provider<bool>((ref) {
  final me = ref.watch(currentUserProvider);
  if (me == null) return false;
  if (!ref.watch(notifikasiDibacaProvider).hasValue) return false;

  return switch (me.role) {
    UserRole.pengguna =>
      ref.watch(myKonsultasiStreamProvider).hasValue &&
          ref.watch(activeEdukasiStreamProvider).hasValue &&
          ref.watch(myPesananProvider).hasValue,
    UserRole.apoteker =>
      ref.watch(antreanKonsultasiStreamProvider).hasValue &&
          ref.watch(ditanganiKonsultasiStreamProvider).hasValue &&
          ref.watch(pesananApotekProvider).hasValue,
    UserRole.superadmin => false,
  };
});
