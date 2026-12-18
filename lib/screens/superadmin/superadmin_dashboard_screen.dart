import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/user_role.dart';
import '../../navigation/route_paths.dart';
import '../../providers/apotek_provider.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/user_admin_provider.dart';
import '../../theme/app_theme.dart';

class SuperAdminDashboardScreen extends ConsumerWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warna = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final users = ref.watch(usersStreamProvider).valueOrNull;
    final apotek = ref.watch(allApotekStreamProvider).valueOrNull;

    String jumlah(UserRole role) =>
        users?.where((u) => u.role == role).length.toString() ?? '-';

    Widget angka(String label, String nilai) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(children: [
                Text(nilai,
                    style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.biru)),
                Text(label, style: const TextStyle(fontSize: 11)),
              ]),
            ),
          ),
        );

    Widget menu(IconData icon, String title, String subtitle, String path) =>
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: CircleAvatar(
              backgroundColor: warna.primaryContainer,
              child: Icon(icon, color: warna.primary),
            ),
            title: Text(title,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold)),
            subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(path),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text('Selamat datang,',
                style: TextStyle(
                    fontSize: 11, color: warna.onSurfaceVariant)),
            Text(user?.nama ?? 'Superadmin',
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              angka('Pengguna', jumlah(UserRole.pengguna)),
              angka('Apoteker', jumlah(UserRole.apoteker)),
              angka('Apotek', apotek?.length.toString() ?? '-'),
            ]),
            const SizedBox(height: 16),
            menu(Icons.people_outline, 'Kelola Pengguna',
                'Lihat dan atur akun', RoutePaths.superadminUsers),
            menu(Icons.medical_services_outlined, 'Kelola Apoteker',
                'Atur akun apoteker', RoutePaths.superadminApoteker),
            menu(Icons.local_pharmacy_outlined, 'Kelola Apotek',
                'Data dan lokasi apotek', RoutePaths.superadminApotek),
            menu(Icons.settings_outlined, 'Pengaturan',
                'Pengaturan aplikasi', RoutePaths.superadminSettings),
          ],
        ),
      ),
    );
  }
}