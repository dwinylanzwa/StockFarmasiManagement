import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/stok_obat.dart';
import '../models/transaksi_stok.dart';
import '../services/stok_controller.dart';
import '../services/stok_service.dart';
import 'current_user_provider.dart';

/// Seluruh stok di apotek tempat Apoteker bertugas, berdasarkan `obatId`.
final myStokProvider =
    StreamProvider.autoDispose<Map<String, StokObat>>((ref) {
  final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
  if (apotekId == null) return Stream.value(const <String, StokObat>{});
  return ref.watch(stokServiceProvider).watchAll(apotekId);
});

/// Stok satu obat di apotek Apoteker.
final myStokObatProvider =
    StreamProvider.autoDispose.family<StokObat, String>((ref, obatId) {
  final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
  if (apotekId == null) return Stream.value(StokObat(obatId: obatId));
  return ref.watch(stokServiceProvider).watchOne(apotekId, obatId);
});

final stokControllerProvider = Provider<StokController>((ref) {
  return StokController(
    stokService: ref.watch(stokServiceProvider),
    currentUser: () => ref.read(currentUserProvider),
  );
});

/// Riwayat transaksi stok di apotek tempat Apoteker bertugas.
final riwayatStokProvider =
    StreamProvider.autoDispose<List<TransaksiStok>>((ref) {
  final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
  if (apotekId == null) return Stream.value(const <TransaksiStok>[]);
  return ref.watch(stokServiceProvider).watchTransaksi(apotekId);
});