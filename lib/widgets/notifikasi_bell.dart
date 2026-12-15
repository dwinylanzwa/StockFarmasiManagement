import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_provider.dart';

/// Ikon lonceng dengan badge jumlah notifikasi belum dibaca.
class NotifikasiBell extends ConsumerWidget {
  const NotifikasiBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider.select((u) => u?.role));
    if (role == null) return const SizedBox.shrink();

    final belumDibaca = ref.watch(jumlahBelumDibacaProvider);

    return IconButton(
      tooltip: 'Notifikasi',
      onPressed: () => context.go(RoutePaths.notifikasiFor(role)),
      icon: Badge(
        isLabelVisible: belumDibaca > 0,
        label: Text(belumDibaca > 99 ? '99+' : '$belumDibaca'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}