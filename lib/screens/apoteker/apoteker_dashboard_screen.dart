import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/current_user_provider.dart';
import '../../widgets/my_apotek_card.dart';
import '../../widgets/notifikasi_bell.dart';
import '../../widgets/pesanan_masuk_card.dart';
import '../../widgets/rbac_debug_panel.dart';
import '../../widgets/stok_alert_card.dart';
import '../../widgets/notifikasi_lonceng.dart';

class ApotekerDashboardScreen extends ConsumerWidget {
  const ApotekerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard Pengguna',
        ), // apoteker: 'Dashboard Apoteker'
        actions: const [NotifikasiLonceng()],
      ),
      body: ListView(
        children: [
          const MyApotekCard(),
          const StokAlertCard(),
          const PesananMasukCard(),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('Kelola Edukasi'),
              subtitle: const Text('Tulis dan kelola artikel untuk Pengguna'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(RoutePaths.apotekerEdukasi),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Halo, ${user?.nama ?? '-'}',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                const Text('Anda login sebagai Apoteker'),
                const SizedBox(height: 24),
                const RbacDebugPanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}