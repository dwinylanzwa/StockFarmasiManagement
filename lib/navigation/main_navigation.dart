import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../widgets/notifikasi_tray_host.dart';
import 'role_navigation.dart';

class MainNavigation extends StatelessWidget {
  const MainNavigation({
    required this.role,
    required this.navigationShell,
    super.key,
  });

  final UserRole role;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final items = RoleNavigation.itemsFor(role);
    final warna = Theme.of(context).colorScheme;
    final pengguna = role == UserRole.pengguna;
    // Urutan Figma: Beranda, Cari, Konsultasi, Edukasi, Profil.
    final urutan = pengguna ? [0, 1, 3, 2, 4] : [0, 1, 2, 3, 4];
    const labelPengguna = ['Beranda', 'Cari', 'Edukasi', 'Konsultasi', 'Profil'];

    Widget tombol(int i) {
      final aktif = i == navigationShell.currentIndex;
      final label = pengguna ? labelPengguna[i] : items[i].label;
      final ikon = pengguna && i == 1 ? Icons.search : items[i].icon;

      return Expanded(
        child: Semantics(
          selected: aktif,
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: () => navigationShell.goBranch(i, initialLocation: aktif),
            child: aktif
                ? Center(
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: warna.primary,
                      child: Icon(ikon, color: warna.onPrimary),
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(ikon, color: warna.onSurfaceVariant),
                      const SizedBox(height: 2),
                      Text(label,
                          maxLines: 1,
                          style: TextStyle(
                              fontSize: 10, color: warna.onSurfaceVariant)),
                    ],
                  ),
          ),
        ),
      );
    }

    return NotifikasiTrayHost(
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Material(
              color: warna.surfaceContainerLowest,
              elevation: 3,
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 66,
                child: Row(children: [for (final i in urutan) tombol(i)]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}