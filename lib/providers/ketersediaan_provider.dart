import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/apotek_penyedia.dart';
import '../models/ketersediaan.dart';
import '../models/lokasi_state.dart';
import '../services/ketersediaan_service.dart';
import 'apotek_provider.dart';
import 'lokasi_provider.dart';

final ketersediaanObatProvider =
    StreamProvider.autoDispose.family<List<Ketersediaan>, String>((ref, obatId) {
  return ref.watch(ketersediaanServiceProvider).watchByObat(obatId);
});

/// Apotek aktif yang menyediakan [obatId] saat ini, siap ditampilkan.
/// Diurutkan menurut jarak jika lokasi Pengguna sudah diketahui.
final apotekPenyediaProvider = Provider.autoDispose
    .family<AsyncValue<List<ApotekPenyedia>>, String>((ref, obatId) {
  final ketersediaanAsync = ref.watch(ketersediaanObatProvider(obatId));
  final apotekAsync = ref.watch(activeApotekStreamProvider);
  final lokasiState = ref.watch(lokasiPenggunaProvider);

  if (ketersediaanAsync.hasError) {
    return AsyncError(
      ketersediaanAsync.error!,
      ketersediaanAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (apotekAsync.hasError) {
    return AsyncError(
      apotekAsync.error!,
      apotekAsync.stackTrace ?? StackTrace.current,
    );
  }

  final ketersediaan = ketersediaanAsync.valueOrNull;
  final apotek = apotekAsync.valueOrNull;
  if (ketersediaan == null || apotek == null) return const AsyncLoading();

  return AsyncData(
    ApotekPenyedia.gabungkan(
      apotek: apotek,
      ketersediaan: ketersediaan,
      now: DateTime.now(),
      lokasi: lokasiState is LokasiTersedia ? lokasiState.koordinat : null,
    ),
  );
});

typedef KetersediaanKey = ({String apotekId, String obatId});

/// Ketersediaan (stok dan harga terbaru) satu obat di satu apotek.
final ketersediaanItemProvider = StreamProvider.autoDispose
    .family<Ketersediaan?, KetersediaanKey>((ref, key) {
  return ref
      .watch(ketersediaanServiceProvider)
      .watchOne(key.apotekId, key.obatId);
});