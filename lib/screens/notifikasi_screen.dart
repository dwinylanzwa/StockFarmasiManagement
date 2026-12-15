import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/notifikasi.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_provider.dart';
import '../utils/formatters.dart';
import '../utils/notifikasi_rute.dart';

class NotifikasiScreen extends ConsumerStatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  ConsumerState<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends ConsumerState<NotifikasiScreen> {
  /// Batas "belum dibaca" diambil sekali saat layar dibuka, agar item baru
  /// tetap tersorot selama layar ini terbuka walau badge sudah dinolkan.
  DateTime? _bacaSampai;

  static IconData _ikon(NotifikasiTipe tipe) => switch (tipe) {
        NotifikasiTipe.konsultasi => Icons.forum_outlined,
        NotifikasiTipe.stok => Icons.inventory_2_outlined,
        NotifikasiTipe.penggunaBaru => Icons.person_add_alt_1_outlined,
        NotifikasiTipe.penugasan => Icons.assignment_ind_outlined,
        NotifikasiTipe.edukasi => Icons.menu_book_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    final meta = ref.watch(notifikasiMetaProvider);
    final items = ref.watch(notifikasiItemsProvider);
    final scheme = Theme.of(context).colorScheme;

    if (_bacaSampai == null && meta.siap) {
      _bacaSampai = meta.lastRead;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(notifikasiMetaProvider.notifier).tandaiSemuaDibaca();
        }
      });
    }
    final batas = _bacaSampai ?? meta.lastRead;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: me == null
          ? const SizedBox.shrink()
          : items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Belum ada notifikasi.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final n = items[index];
                    final baru = n.waktu.isAfter(batas);
                    return ListTile(
                      leading: CircleAvatar(child: Icon(_ikon(n.tipe))),
                      title: Text(
                        n.judul,
                        style: TextStyle(
                          fontWeight: baru ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        '${n.isi}\n${Formatters.dateTime(n.waktu)}',
                      ),
                      isThreeLine: true,
                      trailing: baru
                          ? Icon(Icons.circle, size: 10, color: scheme.primary)
                          : null,
                      onTap: () {
                        final rute = NotifikasiRute.aman(n.rute, me.role);
                        if (rute != null) context.go(rute);
                      },
                    );
                  },
                ),
    );
  }
}