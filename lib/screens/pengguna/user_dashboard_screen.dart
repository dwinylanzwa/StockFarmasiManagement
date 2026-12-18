import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/konsultasi.dart';
import '../../navigation/route_paths.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/edukasi_provider.dart';
import '../../providers/konsultasi_provider.dart';
import '../../providers/obat_provider.dart';
import '../../widgets/notifikasi_lonceng.dart';
import '../../widgets/pesanan_saya_card.dart';

class UserDashboardScreen extends ConsumerWidget {
  const UserDashboardScreen({super.key});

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
    final obat = ref.watch(activeObatStreamProvider);
    final artikel = ref.watch(activeEdukasiStreamProvider);
    final chat = [
      ...ref.watch(myKonsultasiStreamProvider).valueOrNull ??
          const <Konsultasi>[],
    ]..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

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
              Text(label, style: const TextStyle(fontSize: 11)),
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

    Widget gagal(String teks, VoidCallback ulang) => Row(children: [
          Expanded(child: Text(teks)),
          TextButton(onPressed: ulang, child: const Text('Coba lagi')),
        ]);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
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
            TextField(
              readOnly: true,
              onTap: () => context.go(RoutePaths.penggunaObat),
              decoration: const InputDecoration(
                hintText: 'Cari nama obat atau zat aktif',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              menu(Icons.medication_outlined, 'Cari Obat',
                  RoutePaths.penggunaObat),
              menu(Icons.layers_outlined, 'Zat Aktif',
                  RoutePaths.penggunaObat),
              menu(Icons.chat_bubble_outline, 'Konsultasi',
                  RoutePaths.penggunaKonsultasi),
              menu(Icons.menu_book_outlined, 'Edukasi',
                  RoutePaths.penggunaEdukasi),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: warna.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ada pertanyaan soal obat?',
                      style: TextStyle(fontSize: 19, color: warna.onPrimary)),
                  const SizedBox(height: 8),
                  Text(
                    'Konsultasikan dengan apoteker untuk aturan pakai, efek '
                    'samping, dan interaksi obat.',
                    style: TextStyle(fontSize: 11, color: warna.onPrimary),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () =>
                        context.go(RoutePaths.penggunaKonsultasiBaru),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      backgroundColor: warna.onPrimary,
                      foregroundColor: warna.primary,
                    ),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Mulai Konsultasi'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const PesananSayaCard(),
            const SizedBox(height: 12),
            judul('Obat Sering Dicari', RoutePaths.penggunaObat),
            obat.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => gagal('Gagal memuat data obat.',
                  () => ref.invalidate(activeObatStreamProvider)),
              data: (list) => list.isEmpty
                  ? const Text('Belum ada data obat.')
                  : Column(children: [
                      for (final o in list.take(3))
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: const Icon(Icons.medication_outlined),
                            title: Text(o.displayName,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                '${o.bentuk.label} · ${o.golongan.label}',
                                style: const TextStyle(fontSize: 11)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context
                                .go(RoutePaths.penggunaObatDetail(o.id)),
                          ),
                        ),
                    ]),
            ),
            judul('Edukasi Kesehatan', RoutePaths.penggunaEdukasi),
            artikel.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => gagal('Gagal memuat artikel.',
                  () => ref.invalidate(activeEdukasiStreamProvider)),
              data: (list) => list.isEmpty
                  ? const Text('Belum ada artikel.')
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final a in list.take(5))
                            SizedBox(
                              width: 220,
                              child: Card(
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => context.go(
                                      RoutePaths.penggunaEdukasiDetail(a.id)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          height: 90,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: warna.primaryContainer,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Icon(Icons.menu_book_outlined,
                                              size: 40,
                                              color: warna.onPrimaryContainer),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(a.judul,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold)),
                                        Text(a.kategori.label,
                                            style:
                                                const TextStyle(fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 12),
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
                    'Periksa zat aktif di kemasan agar tidak mengonsumsi dua '
                    'obat dengan kandungan yang sama.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF824704)),
                  ),
                ),
              ]),
            ),
            if (chat.isNotEmpty) ...[
              const SizedBox(height: 16),
              judul('Konsultasi Terakhir'),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading:
                      const CircleAvatar(child: Icon(Icons.person_outline)),
                  title: Text(chat.first.apotekerNama ?? 'Menunggu apoteker'),
                  subtitle: Text(chat.first.lastMessage,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Text(chat.first.status.label),
                  onTap: () => context.go(
                      RoutePaths.penggunaKonsultasiDetail(chat.first.id)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}