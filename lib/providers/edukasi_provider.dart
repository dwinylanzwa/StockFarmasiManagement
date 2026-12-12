import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/edukasi.dart';
import '../services/edukasi_controller.dart';
import '../services/edukasi_service.dart';
import 'current_user_provider.dart';

/// Artikel aktif saja (untuk Pengguna).
final activeEdukasiStreamProvider =
    StreamProvider.autoDispose<List<Edukasi>>((ref) {
  return ref.watch(edukasiServiceProvider).watchEdukasi(activeOnly: true);
});

/// Semua artikel termasuk yang nonaktif (untuk Apoteker).
final allEdukasiStreamProvider =
    StreamProvider.autoDispose<List<Edukasi>>((ref) {
  return ref.watch(edukasiServiceProvider).watchEdukasi(activeOnly: false);
});

final edukasiByIdProvider =
    StreamProvider.autoDispose.family<Edukasi?, String>((ref, id) {
  return ref.watch(edukasiServiceProvider).watchById(id);
});

final edukasiControllerProvider = Provider<EdukasiController>((ref) {
  return EdukasiController(
    edukasiService: ref.watch(edukasiServiceProvider),
    currentUser: () => ref.read(currentUserProvider),
  );
});