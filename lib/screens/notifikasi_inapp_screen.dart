
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/notifikasi_item.dart';
import '../models/user_role.dart';
import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_inapp_provider.dart';

/// Daftar notifikasi untuk Pengguna dan Apoteker.
class NotifikasiInAppScreen extends ConsumerWidget {
  const NotifikasiInAppScreen({super.key});

  static String _tujuan(NotifikasiItem item, UserRole role) {
    if (item.jenis == NotifikasiJenis.artikelBaru) {
      return '${RoutePaths.penggunaEdukasi}/${item.artikelId}';
    }

    final jenisPesanan = switch (item.jenis) {
      NotifikasiJenis.resepDisetujui ||
      NotifikasiJenis.resepDitolak ||
      NotifikasiJenis.pesananDiproses ||
      NotifikasiJenis.pesananDikirim ||
      NotifikasiJenis.pesananSelesai ||
      NotifikasiJenis.pesananBaru ||
      NotifikasiJenis.pembayaranDiterima => true,
      _ => false,
    };

    if (jenisPesanan) {
      return switch (role) {
        UserRole.pengguna =>
          RoutePaths.penggunaPesananDetail(item.pesananId),
        UserRole.apoteker =>
          RoutePaths.apotekerPesananDetail(item.pesananId),
        UserRole.superadmin => RoutePaths.superadmin,
      };
    }

    return switch (role) {
      UserRole.pengguna => RoutePaths.penggunaKonsultasiDetail(
        item.konsultasiId,
      ),
      UserRole.apoteker => RoutePaths.apotekerKonsultasiDetail(
        item.konsultasiId,
      ),
      UserRole.superadmin => RoutePaths.superadmin,
    };
  }

  static IconData _ikon(NotifikasiJenis jenis) {
    return switch (jenis) {
      NotifikasiJenis.pesanBaru => Icons.chat_bubble_outline,
      NotifikasiJenis.konsultasiBaru => Icons.mark_unread_chat_alt_outlined,
      NotifikasiJenis.konsultasiDiambil => Icons.how_to_reg_outlined,
      NotifikasiJenis.artikelBaru => Icons.article_outlined,
      NotifikasiJenis.resepDisetujui => Icons.verified_outlined,
      NotifikasiJenis.resepDitolak => Icons.cancel_outlined,
      NotifikasiJenis.pesananDiproses => Icons.inventory_2_outlined,
      NotifikasiJenis.pesananDikirim => Icons.local_shipping_outlined,
      NotifikasiJenis.pesananSelesai => Icons.check_circle_outline,
      NotifikasiJenis.pesananBaru => Icons.shopping_bag_outlined,
      NotifikasiJenis.pembayaranDiterima => Icons.payments_outlined,
    };
  }

  static String _waktuLalu(DateTime waktu) {
    final selisih = DateTime.now().difference(waktu);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} mnt lalu';
    if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
    return '${selisih.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);
    final items = ref.watch(notifikasiListProvider);
    final dibaca =
        ref.watch(notifikasiDibacaProvider).valueOrNull ?? const <String>{};
    final adaBelumDibaca = items.any((e) => !dibaca.contains(e.key));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (adaBelumDibaca)
            IconButton(
              tooltip: 'Tandai semua dibaca',
              icon: const Icon(Icons.done_all),
              onPressed: () => ref
                  .read(notifikasiDibacaProvider.notifier)
                  .tandaiSemuaDibaca(),
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(child: Text('Belum ada notifikasi.'))
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                final belum = !dibaca.contains(item.key);

                return ListTile(
                  leading: Icon(
                    _ikon(item.jenis),
                    color: belum ? scheme.primary : scheme.outline,
                  ),
                  title: Text(
                    item.judul,
                    style: TextStyle(
                      fontWeight: belum ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    item.isi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _waktuLalu(item.waktu),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      if (belum)
                        Icon(Icons.circle, size: 10, color: scheme.primary),
                    ],
                  ),
                  onTap: () {
                    ref.read(notifikasiDibacaProvider.notifier).tandaiDibaca([
                      item.key,
                    ]);

                    if (me != null) {
                      context.go(_tujuan(item, me.role));
                    }
                  },
                );
              },
            ),
    );
  }
}
