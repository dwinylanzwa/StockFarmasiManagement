import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/konsultasi.dart';
import '../models/pesan.dart';
import '../services/konsultasi_controller.dart';
import '../services/konsultasi_service.dart';
import 'current_user_provider.dart';

/// Konsultasi milik Pengguna yang sedang login.
final myKonsultasiStreamProvider =
    StreamProvider.autoDispose<List<Konsultasi>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(const <Konsultasi>[]);
  return ref.watch(konsultasiServiceProvider).watchMilikPengguna(uid);
});

/// Antrean konsultasi yang belum diambil (untuk Apoteker).
final antreanKonsultasiStreamProvider =
    StreamProvider.autoDispose<List<Konsultasi>>((ref) {
  return ref.watch(konsultasiServiceProvider).watchAntrean();
});

/// Konsultasi yang ditangani Apoteker yang sedang login.
final ditanganiKonsultasiStreamProvider =
    StreamProvider.autoDispose<List<Konsultasi>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(const <Konsultasi>[]);
  return ref.watch(konsultasiServiceProvider).watchDitangani(uid);
});

final konsultasiByIdProvider =
    StreamProvider.autoDispose.family<Konsultasi?, String>((ref, id) {
  return ref.watch(konsultasiServiceProvider).watchById(id);
});

final pesanKonsultasiProvider =
    StreamProvider.autoDispose.family<List<Pesan>, String>((ref, id) {
  return ref.watch(konsultasiServiceProvider).watchPesan(id);
});

final konsultasiControllerProvider = Provider<KonsultasiController>((ref) {
  return KonsultasiController(
    konsultasiService: ref.watch(konsultasiServiceProvider),
    currentUser: () => ref.read(currentUserProvider),
  );
});