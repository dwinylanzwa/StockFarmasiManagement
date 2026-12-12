import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/edukasi_provider.dart';
import '../../widgets/edukasi_browser.dart';

class PenggunaEdukasiScreen extends ConsumerWidget {
  const PenggunaEdukasiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edukasi')),
      body: EdukasiBrowser(
        edukasiAsync: ref.watch(activeEdukasiStreamProvider),
        onRetry: () => ref.invalidate(activeEdukasiStreamProvider),
        onTap: (item) =>
            context.go(RoutePaths.penggunaEdukasiDetail(item.id)),
      ),
    );
  }
}