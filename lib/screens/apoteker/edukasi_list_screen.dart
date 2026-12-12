import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/edukasi_provider.dart';
import '../../widgets/edukasi_browser.dart';

/// Daftar semua artikel (termasuk nonaktif) untuk Apoteker.
class ApotekerEdukasiScreen extends ConsumerWidget {
  const ApotekerEdukasiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Edukasi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(RoutePaths.apotekerEdukasiTambah),
        icon: const Icon(Icons.add),
        label: const Text('Tulis Artikel'),
      ),
      body: EdukasiBrowser(
        edukasiAsync: ref.watch(allEdukasiStreamProvider),
        onRetry: () => ref.invalidate(allEdukasiStreamProvider),
        onTap: (item) =>
            context.go(RoutePaths.apotekerEdukasiDetail(item.id)),
        bottomInset: 96,
      ),
    );
  }
}