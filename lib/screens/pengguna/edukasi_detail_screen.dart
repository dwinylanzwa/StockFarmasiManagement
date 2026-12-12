import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/edukasi.dart';
import '../../providers/edukasi_provider.dart';
import '../../utils/formatters.dart';

class EdukasiDetailScreen extends ConsumerWidget {
  const EdukasiDetailScreen({required this.edukasiId, super.key});

  final String edukasiId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(edukasiByIdProvider(edukasiId));

    return Scaffold(
      appBar: AppBar(title: const Text('Artikel')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        // Artikel nonaktif ditolak Rules, sehingga tampil sebagai error.
        error: (_, _) => const Center(child: Text('Artikel tidak tersedia.')),
        data: (item) => item == null
            ? const Center(child: Text('Artikel tidak ditemukan.'))
            : _Article(item: item),
      ),
    );
  }
}

class _Article extends StatelessWidget {
  const _Article({required this.item});

  final Edukasi item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(item.kategori.label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(item.judul, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Oleh ${item.penulisNama} • ${Formatters.date(item.createdAt)}',
          style: theme.textTheme.bodySmall,
        ),
        if (item.ringkasan.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            item.ringkasan,
            style: theme.textTheme.bodyLarge
                ?.copyWith(fontStyle: FontStyle.italic),
          ),
        ],
        const Divider(height: 32),
        SelectableText(item.isi, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        Text(
          'Informasi ini bersifat edukasi dan tidak menggantikan konsultasi '
          'dengan dokter atau apoteker.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}