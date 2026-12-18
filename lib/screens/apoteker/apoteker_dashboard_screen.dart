import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/route_paths.dart';
import '../../providers/current_user_provider.dart';
import '../../widgets/my_apotek_card.dart';
import '../../widgets/notifikasi_lonceng.dart';
import '../../widgets/pesanan_masuk_card.dart';
import '../../widgets/stok_alert_card.dart';

class ApotekerDashboardScreen extends ConsumerWidget {
  const ApotekerDashboardScreen({super.key});

  String get _salam {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi,';
    if (jam < 15) return 'Selamat siang,';
    if (jam < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warna = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);

    Widget menu(IconData ikon, String label, String tujuan) => Expanded(
          child: InkWell(
            onTap: () => context.go(tujuan),
            borderRadius: BorderRadius.circular(12),
            child: Column(children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: warna.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ikon, color: warna.onPrimaryContainer),
              ),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11)),
            ]),
          ),
        );

    Widget judul(String teks, [String? tujuan]) => Row(
          children: [
            Expanded(
              child: Text(teks,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            if (tujuan != null)
              TextButton(
                onPressed: () => context.go(tujuan),
                child: const Text('Lihat semua',
                    style: TextStyle(fontSize: 11)),
              ),
          ],
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // ==== HEADER: sapaan + lonceng (senada UserDashboard) ====
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_salam,
                        style: TextStyle(
                            fontSize: 11, color: warna.onSurfaceVariant)),
                    Text(user?.nama ?? '-',
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Material(
                color: warna.surfaceContainerLowest,
                shape: CircleBorder(
                    side: BorderSide(color: warna.outlineVariant)),
                child: const NotifikasiLonceng(),
              ),
            ]),
            const SizedBox(height: 16),

            // ==== KARTU HIGHLIGHT (senada banner konsultasi di UserDashboard) ====
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: warna.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kelola persediaan dan layanan apotek',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: warna.onPrimary)),
                  const SizedBox(height: 8),
                  Text(
                    'Pantau stok, batch, obat near expired, dan pesanan masuk '
                    'dari satu tempat.',
                    style: TextStyle(fontSize: 11, color: warna.onPrimary),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => context.go(RoutePaths.apotekerStok),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      backgroundColor: warna.onPrimary,
                      foregroundColor: warna.primary,
                    ),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Kelola Stok'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ==== FITUR LAMA: MyApotekCard ====
            const MyApotekCard(),
            const SizedBox(height: 12),

            // ==== FITUR LAMA: StokAlertCard (dengan judul section) ====
            judul('Peringatan Stok', RoutePaths.apotekerStok),
            const SizedBox(height: 8),
            const StokAlertCard(),
            const SizedBox(height: 12),

            // ==== FITUR LAMA: PesananMasukCard (dengan judul section) ====
            judul('Pesanan Masuk', RoutePaths.apotekerPesanan),
            const SizedBox(height: 8),
            const PesananMasukCard(),
            const SizedBox(height: 12),

            // ==== FITUR LAMA: Kelola Edukasi ====
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Kelola Edukasi'),
                subtitle:
                    const Text('Tulis dan kelola artikel untuk Pengguna'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(RoutePaths.apotekerEdukasi),
              ),
            ),
            const SizedBox(height: 12),

            // ==== BANNER PENGINGAT (senada banner kuning UserDashboard) ====
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9EBDA),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber, color: Color(0xFF824704)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Prioritaskan pengeluaran obat dengan metode FEFO agar '
                    'obat near expired tidak menumpuk.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF824704)),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}