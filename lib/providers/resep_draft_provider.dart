import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/resep.dart';
import 'current_user_provider.dart';
import 'keranjang_provider.dart';

/// Foto resep yang sedang disiapkan untuk checkout (hanya di memori).
class ResepDraftNotifier extends Notifier<ResepDraft?> {
  @override
  ResepDraft? build() {
    // Ganti user atau logout membuang draft.
    ref.watch(currentUserProvider.select((u) => u?.uid));
    // Tidak ada lagi obat wajib resep di keranjang: draft tidak berguna.
    ref.listen<bool>(
      keranjangProvider.select((k) => k.adaWajibResep),
      (_, ada) {
        if (!ada) state = null;
      },
    );
    return null;
  }

  void simpan(ResepDraft draft) => state = draft;

  void hapus() => state = null;
}

final resepDraftProvider = NotifierProvider<ResepDraftNotifier, ResepDraft?>(
  ResepDraftNotifier.new,
);