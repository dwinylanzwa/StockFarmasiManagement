import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/notifikasi_inapp_provider.dart';

/// Ikon lonceng untuk AppBar. Badge menunjukkan jumlah notif belum dibaca.
/// Tidak tampil untuk superadmin (tidak punya notifikasi).
class NotifikasiLonceng extends ConsumerWidget {
  const NotifikasiLonceng({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);
    if (me == null || me.role == UserRole.superadmin) {
      return const SizedBox.shrink();
    }

    final jumlah = ref.watch(notifikasiBelumDibacaProvider).length;

    return IconButton(
      tooltip: 'Notifikasi',
      icon: Badge.count(
        count: jumlah,
        isLabelVisible: jumlah > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.go(RoutePaths.notifikasiFor(me.role)),
    );
  }
}
