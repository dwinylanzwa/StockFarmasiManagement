import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/konsultasi.dart';
import '../utils/formatters.dart';
import 'konsultasi_status_chip.dart';

/// Daftar konsultasi. Dipakai Pengguna dan Apoteker; sumber data dan aksi
/// ketuk ditentukan pemakainya.
class KonsultasiList extends StatelessWidget {
  const KonsultasiList({
    required this.async,
    required this.onRetry,
    required this.onTap,
    required this.emptyText,
    this.showPengguna = false,
    this.bottomInset = 0,
    super.key,
  });

  final AsyncValue<List<Konsultasi>> async;
  final VoidCallback onRetry;
  final ValueChanged<Konsultasi> onTap;
  final String emptyText;

  /// `true` untuk Apoteker (menampilkan nama Pengguna). `false` untuk
  /// Pengguna (menampilkan nama Apoteker penangan).
  final bool showPengguna;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat konsultasi.'),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(emptyText, textAlign: TextAlign.center),
            ),
          );
        }
        return ListView.separated(
          padding: EdgeInsets.only(bottom: bottomInset),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = list[index];
            final siapa = showPengguna
                ? item.penggunaNama
                : (item.apotekerNama ?? 'Menunggu apoteker');
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.forum_outlined)),
              title: Text(item.topik),
              subtitle: Text(
                '$siapa • ${Formatters.dateTime(item.lastMessageAt)}\n'
                '${item.lastMessage}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: KonsultasiStatusChip(status: item.status),
              onTap: () => onTap(item),
            );
          },
        );
      },
    );
  }
}