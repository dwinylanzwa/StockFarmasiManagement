import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lokasi_state.dart';
import '../services/lokasi_service.dart';
import 'current_user_provider.dart';

/// Lokasi Pengguna. Hanya di memori, tidak pernah ditulis ke penyimpanan
/// atau server, dan dihapus saat user berganti atau logout.
class LokasiPenggunaNotifier extends Notifier<LokasiState> {
  /// Penanda permintaan terbaru, agar hasil permintaan lama (mis. yang
  /// selesai setelah logout) diabaikan.
  int _permintaan = 0;

  @override
  LokasiState build() {
    ref.listen<String?>(currentUserProvider.select((u) => u?.uid), (_, _) {
      _permintaan++;
      state = const LokasiBelumDiminta();
    });
    return const LokasiBelumDiminta();
  }

  /// Meminta lokasi (dan izin jika perlu), atau memperbaruinya.
  Future<void> perbarui() async {
    if (state is LokasiMemuat) return;

    final id = ++_permintaan;
    state = const LokasiMemuat();
    try {
      final koordinat = await ref.read(lokasiServiceProvider).ambilLokasi();
      if (id != _permintaan) return;
      state = LokasiTersedia(koordinat);
    } on LokasiException catch (e) {
      if (id != _permintaan) return;
      state = LokasiBermasalah(e.masalah);
    }
  }

  Future<void> bukaPengaturanLokasi() {
    return ref.read(lokasiServiceProvider).bukaPengaturanLokasi();
  }

  Future<void> bukaPengaturanAplikasi() {
    return ref.read(lokasiServiceProvider).bukaPengaturanAplikasi();
  }
}

final lokasiPenggunaProvider =
    NotifierProvider<LokasiPenggunaNotifier, LokasiState>(
  LokasiPenggunaNotifier.new,
);